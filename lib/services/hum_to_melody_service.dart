import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../core/app_logger.dart';
import '../models/composer_note.dart';
import '../models/composer_score.dart';

/// Transcription mélodique ultra-précise (niveau pro, optimisée mobile).
/// Compense le matériel bas de gamme : gain auto, seuil de bruit adaptatif, maintien du pitch.
class HumToMelodyService {
  HumToMelodyService._();

  static const int sampleRate = 44100;
  static const double a4 = 440.0;

  static const double minFreqHz = 55.0;
  static const double maxFreqHz = 1200.0;

  // Passe-bande voix : 80 Hz – 1000 Hz (recommandé pour chant/fredonnement)
  static const double bandpassLowHz = 80.0;
  static const double bandpassHighHz = 1000.0;

  static const int yinWindowMs = 100;
  static const int yinStepMs = 28; // Pas plus fin pour frontières de notes précises

  static const double silenceRmsThresholdMin = 0.006; // Plancher (micro très faible)
  static const double silenceRmsThresholdMax = 0.025; // Plafond (micro bruyant)
  static const int minNoteMs = 80;
  /// Maintien du pitch quand YIN échoue (micro bas de gamme) : max 2 frames
  static const int pitchHoldMaxFrames = 2;

  static const double yinThreshold = 0.15;
  static const double preEmphasisCoef = 0.97;

  // Regroupement : variation < 20 cents = même note (plus précis qu'à 30)
  static const double sameNoteCents = 20.0;
  static const double sameNoteSemitones = sameNoteCents / 100.0;

  // Spectral flux (fenêtre FFT, hop)
  static const int fftSize = 1024;
  static const int fluxHopSamples = 256;
  static const int fluxMaxPrevFrames = 3; // Superflux : max sur N frames précédentes
  static const double fluxThresholdMedianFactor = 1.2; // seuil = médiane + k * (p75-p25)
  static const int onsetMinDistanceMs = 45; // distance min entre deux onsets (évite doubles)

  // BPM : plage réaliste pour fredonnement
  static const int bpmMin = 60;
  static const int bpmMax = 180;
  static const int bpmDefault = 120;

  /// Lit le PCM 16-bit mono depuis le WAV.
  static Future<(List<int>, int)?> _readWavPcm(String path) async {
    try {
      final file = File(path);
      final bytes = await file.readAsBytes();
      if (bytes.length < 44) return null;
      final data = ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.length);
      final numChannels = data.getUint16(22, Endian.little);
      final bitsPerSample = data.getUint16(34, Endian.little);
      final sampleRateFromFile = data.getUint32(24, Endian.little);
      if (numChannels != 1 || bitsPerSample != 16) return null;
      final sr = sampleRateFromFile > 0 ? sampleRateFromFile : sampleRate;
      final numSamples = (bytes.length - 44) ~/ 2;
      final samples = <int>[];
      for (var i = 0; i < numSamples; i++) {
        samples.add(data.getInt16(44 + i * 2, Endian.little));
      }
      return (samples, sr);
    } catch (e, st) {
      AppLogger.warning('HumToMelodyService._readWavPcm', e);
      AppLogger.debug('_readWavPcm stack', st);
      return null;
    }
  }

  /// Passe-bande 80–1000 Hz : cascade HP 80 Hz + LP 1000 Hz (ordre 1).
  /// Réduit bruit basse fréquence et résonances au-delà de la voix.
  static List<double> _bandpass(List<double> x, int sr) {
    final out = List<double>.filled(x.length, 0);
    final dt = 1.0 / sr;
    // High-pass 80 Hz : y = α*(y_1 + x - x_1), α = (τ-T)/(τ+T), τ = 1/(2πf)
    final tauHp = 1.0 / (2 * pi * bandpassLowHz);
    final alphaHp = (tauHp - dt) / (tauHp + dt);
    out[0] = x[0];
    for (var i = 1; i < x.length; i++) {
      out[i] = alphaHp * (out[i - 1] + x[i] - x[i - 1]);
    }
    // Low-pass 1000 Hz : y = α*y_1 + (1-α)*x, α = exp(-2πf*T)
    final alphaLp = exp(-2 * pi * bandpassHighHz * dt);
    final oneMinusAlpha = 1.0 - alphaLp;
    final lp = List<double>.filled(x.length, 0);
    lp[0] = out[0];
    for (var i = 1; i < out.length; i++) {
      lp[i] = alphaLp * lp[i - 1] + oneMinusAlpha * out[i];
    }
    return lp;
  }

  /// Pré-accentuation : y[n] = x[n] - α·x[n-1]. [coef] plus fort = plus d'aigus (micro faible).
  static List<double> _preEmphasis(List<double> x, {double coef = preEmphasisCoef}) {
    final out = List<double>.filled(x.length, 0);
    out[0] = x[0];
    for (var i = 1; i < x.length; i++) {
      out[i] = x[i] - coef * x[i - 1];
    }
    return out;
  }

  /// Estime le plancher de bruit (début = ambiance, ou 10 % des frames les plus calmes).
  static double _estimateNoiseFloor(List<double> signal, int sr, int frameLen, int step) {
    final headSamples = (sr * 0.2).round().clamp(frameLen, signal.length - 1);
    var sumRms = 0.0;
    var count = 0;
    for (var pos = 0; pos + frameLen <= headSamples; pos += step) {
      sumRms += _rms(signal.sublist(pos, pos + frameLen));
      count++;
    }
    if (count > 0) return sumRms / count;
    return silenceRmsThresholdMin;
  }

  /// Gain automatique + soft-clip : compense micro faible, évite saturation.
  static List<double> _autoGainAndSoftClip(List<double> x, int sr, int frameLen, int step) {
    var maxRms = 0.0;
    for (var pos = 0; pos + frameLen <= x.length; pos += step) {
      final r = _rms(x.sublist(pos, pos + frameLen));
      if (r > maxRms) maxRms = r;
    }
    if (maxRms < 0.001) return x;
    const targetRms = 0.22;
    final gain = (targetRms / maxRms).clamp(1.0, 8.0);
    final out = List<double>.filled(x.length, 0);
    for (var i = 0; i < x.length; i++) {
      var v = x[i] * gain;
      if (v.abs() > 0.9) {
        final t = (v.abs() - 0.9) * 10;
        final th = (exp(2 * t) - 1) / (exp(2 * t) + 1);
        v = v.sign * (0.9 + 0.1 * th);
      }
      out[i] = v.clamp(-1.0, 1.0);
    }
    return out;
  }

  /// Réduit les pics isolés (clics micro / ADC bas de gamme).
  static List<double> _despike(List<double> x, {int halfWin = 3, double threshold = 4.0}) {
    final out = List<double>.from(x);
    for (var i = halfWin; i < x.length - halfWin; i++) {
      var sum = 0.0;
      for (var k = i - halfWin; k <= i + halfWin; k++) {
        if (k != i) sum += x[k].abs();
      }
      final localAvg = sum / (2 * halfWin);
      if (localAvg > 1e-10 && x[i].abs() > threshold * localAvg) {
        out[i] = (out[i - 1] + out[i + 1]) / 2;
      }
    }
    return out;
  }

  /// Fenêtre de Hann : réduit le leakage spectral, améliore la précision pitch/FFT.
  static void _applyHann(List<double> x) {
    final n = x.length;
    for (var i = 0; i < n; i++) {
      x[i] *= 0.5 * (1 - cos(2 * pi * i / (n - 1)));
    }
  }

  /// RMS (fenêtre normalisée).
  static double _rms(List<double> samples) {
    if (samples.isEmpty) return 0.0;
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
    }
    return sqrt(sum / samples.length);
  }

  /// YIN : fonction de différence d(τ) = Σ (x_j - x_{j+τ})².
  static double _yinDifference(List<double> x, int tau, int w) {
    var sum = 0.0;
    for (var j = 0; j < w - tau; j++) {
      final d = x[j] - x[j + tau];
      sum += d * d;
    }
    return sum;
  }

  /// YIN : d'(τ) = d(τ) / [(1/τ) Σ_{j=1}^{τ} d(j)]. Retourne (période, confiance 0..1).
  /// Correction sous-harmonique : si 2*τ a aussi un d' bas, la fondamentale est à 2*τ.
  static (double?, double?) _yinPeriodAndConfidence(List<double> x, int sr) {
    final w = x.length;
    final minLag = (sr / maxFreqHz).round().clamp(2, w ~/ 2 - 1);
    final maxLag = (sr / minFreqHz).round().clamp(minLag + 2, w ~/ 2 - 1);

    final d = List<double>.filled(maxLag + 1, 0);
    for (var tau = 1; tau <= maxLag; tau++) {
      d[tau] = _yinDifference(x, tau, w);
    }

    var cumSum = 0.0;
    final dNorm = List<double>.filled(maxLag + 1, 1.0);
    for (var tau = 1; tau <= maxLag; tau++) {
      cumSum += d[tau];
      dNorm[tau] = d[tau] * tau / (cumSum > 1e-20 ? cumSum : 1e-20);
    }

    var bestTau = minLag;
    for (var tau = minLag; tau <= maxLag; tau++) {
      if (dNorm[tau] < dNorm[bestTau]) bestTau = tau;
    }
    if (dNorm[bestTau] > 0.5) return (null, null);

    for (var tau = minLag; tau <= maxLag; tau++) {
      if (dNorm[tau] < yinThreshold) {
        bestTau = tau;
        break;
      }
    }

    // Sous-harmonique : si d'(2*tau) est aussi bon, la fondamentale est à 2*tau (évite 2*F0).
    final tau2 = bestTau * 2;
    if (tau2 <= maxLag && dNorm[tau2] < 0.25 && (sr / tau2) >= minFreqHz) {
      bestTau = tau2;
    }

    final t = bestTau;
    final l = t > minLag ? dNorm[t - 1] : dNorm[t];
    final c = dNorm[t];
    final r = t < maxLag ? dNorm[t + 1] : dNorm[t];
    var peakTau = t.toDouble();
    if (l < c && r < c) {
      final denom = l - 2 * c + r;
      if (denom.abs() > 1e-10) {
        final delta = 0.5 * (l - r) / denom;
        if (delta.abs() <= 1.0) peakTau = t + delta;
      }
    }
    final confidence = (1.0 - c).clamp(0.0, 1.0);
    return (peakTau, confidence);
  }

  /// Estime F0 (Hz) avec YIN. Fenêtre préalablement fenêtrée (Hann) pour précision max.
  static double? _estimatePitchYin(List<double> window, int sr) {
    if (window.length < 1024) return null;
    final (period, _) = _yinPeriodAndConfidence(window, sr);
    if (period == null || period < 2) return null;
    final hz = sr / period;
    if (hz < minFreqHz || hz > maxFreqHz) return null;
    return hz;
  }

  /// Convertit un midi arrondi en (noteIndex, octave) pour le compositeur.
  static (int noteIndex, int octave) _midiRoundToNote(int midiRound) {
    final octave = ((midiRound ~/ 12) - 2).clamp(1, 3);
    final noteIndex = (midiRound % 12).clamp(0, 11);
    return (noteIndex, octave);
  }

  static double _frequencyToMidi(double hz) => 12 * log(hz / a4) / ln2 + 69;

  /// Snap un temps (ms) sur la grille de la noire (résolution = 1/4 de noire).
  static int _snapToGridMs(int timeMs, int bpm) {
    final quarterMs = 60000 ~/ bpm;
    final gridMs = quarterMs ~/ 4; // seize de noire
    if (gridMs <= 0) return timeMs;
    return ((timeMs + gridMs ~/ 2) ~/ gridMs) * gridMs;
  }

  /// Quantifie la durée en ms vers (duration, dotted). Grille fine + triplets (12 = croche en triolet).
  static (int duration, bool dotted) _quantizeDurationMs(int durationMs, int bpm) {
    final quarterMs = 60000.0 / bpm;
    final durationBeats = durationMs / quarterMs;
    if (durationBeats <= 0.03) return (32, false);
    const candidates = <(int, bool)>[
      (32, false), (16, false), (16, true), (12, false), (8, false), (8, true),
      (4, false), (4, true), (2, false),
    ];
    const beatValues = [
      0.25, 0.5, 0.75, 1 / 3, 1.0, 1.5, 2.0, 3.0, 4.0,
    ];
    var best = (4, false);
    var bestErr = 1e9;
    for (var i = 0; i < candidates.length && i < beatValues.length; i++) {
      final err = (durationBeats - beatValues[i]).abs();
      if (err < bestErr) {
        bestErr = err;
        best = candidates[i];
      }
    }
    return best;
  }

  static double _median(List<double> list) {
    if (list.isEmpty) return 0;
    final sorted = List<double>.from(list)..sort();
    final m = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[m];
    return (sorted[m - 1] + sorted[m]) / 2;
  }

  /// FFT radix-2 in-place (complex). [re, im, re, im, ...]. N = power of 2.
  static void _fft(List<double> data, bool inverse) {
    final n = data.length ~/ 2;
    var j = 0;
    for (var i = 0; i < n; i++) {
      if (i < j) {
        final tRe = data[i * 2], tIm = data[i * 2 + 1];
        data[i * 2] = data[j * 2];
        data[i * 2 + 1] = data[j * 2 + 1];
        data[j * 2] = tRe;
        data[j * 2 + 1] = tIm;
      }
      var m = n;
      while (j >= m && m >= 2) {
        j -= m;
        m ~/= 2;
      }
      j += m;
    }
    var mmax = 2;
    while (n > mmax) {
      final istep = mmax * 2;
      final theta = (inverse ? 2 : -2) * pi / mmax;
      final wtemp = sin(0.5 * theta);
      final wpr = -2 * wtemp * wtemp;
      final wpi = sin(theta);
      var wr = 1.0, wi = 0.0;
      for (var m = 0; m < mmax; m += 2) {
        for (var i = m; i < n; i += istep) {
          final j = i + mmax;
          final tr = wr * data[j] - wi * data[j + 1];
          final ti = wr * data[j + 1] + wi * data[j];
          data[j] = data[i] - tr;
          data[j + 1] = data[i + 1] - ti;
          data[i] += tr;
          data[i + 1] += ti;
        }
        final wrOld = wr;
        wr = wrOld * wpr - wi * wpi + wrOld;
        wi = wi * wpr + wrOld * wpi + wi;
      }
      mmax = istep;
    }
    if (inverse) {
      for (var i = 0; i < data.length; i++) {
        data[i] /= n;
      }
    }
  }

  /// Spectre de magnitude (bins 0..N/2). Fenêtre de Hann pour réduire leakage.
  static List<double> _magnitudeSpectrum(List<double> frame) {
    final n = fftSize;
    final data = List<double>.filled(n * 2, 0);
    for (var i = 0; i < frame.length && i < n; i++) {
      data[i * 2] = frame[i] * (0.5 * (1 - cos(2 * pi * i / (n - 1))));
    }
    _fft(data, false);
    final mag = <double>[];
    for (var k = 0; k <= n ~/ 2; k++) {
      mag.add(sqrt(data[k * 2] * data[k * 2] + data[k * 2 + 1] * data[k * 2 + 1]));
    }
    return mag;
  }

  /// Superflux : flux = Σ max(0, mag_t - max(mag sur N frames précédentes)). Réduit faux positifs vibrato.
  static List<double> _spectralFluxEnvelope(List<double> signal, int sr) {
    const hop = fluxHopSamples;
    const win = fftSize;
    final flux = <double>[];
    final magHistory = <List<double>>[];
    var pos = 0;
    while (pos + win <= signal.length) {
      final frame = signal.sublist(pos, pos + win);
      final mag = _magnitudeSpectrum(frame);
      if (magHistory.isNotEmpty && magHistory.first.length == mag.length) {
        final nPrev = min(fluxMaxPrevFrames, magHistory.length);
        var sum = 0.0;
        for (var k = 0; k < mag.length; k++) {
          var maxPrev = 0.0;
          for (var t = 0; t < nPrev; t++) {
            if (magHistory[magHistory.length - 1 - t][k] > maxPrev) {
              maxPrev = magHistory[magHistory.length - 1 - t][k];
            }
          }
          final d = mag[k] - maxPrev;
          if (d > 0) sum += d;
        }
        flux.add(sum / mag.length);
      }
      magHistory.add(mag);
      if (magHistory.length > fluxMaxPrevFrames + 1) magHistory.removeAt(0);
      pos += hop;
    }
    return flux;
  }

  /// Pics du flux avec seuil adaptatif (médiane + k*IQR) et distance minimale entre onsets.
  static List<int> _fluxOnsetSamples(List<double> flux, int sr) {
    if (flux.length < 3) return [0];
    final sorted = List<double>.from(flux)..sort();
    final med = sorted[sorted.length ~/ 2];
    final p25 = sorted[sorted.length ~/ 4];
    final p75 = sorted[(3 * sorted.length) ~/ 4];
    final spread = (p75 - p25).clamp(1e-10, double.infinity);
    final threshold = med + fluxThresholdMedianFactor * spread;
    final minDistanceFrames = (onsetMinDistanceMs * sr / 1000 / fluxHopSamples).round().clamp(1, flux.length);
    final onsets = <int>[0];
    var lastOnsetFrame = 0;
    for (var i = 1; i < flux.length - 1; i++) {
      if (i - lastOnsetFrame < minDistanceFrames) continue;
      if (flux[i] > threshold && flux[i] > flux[i - 1] && flux[i] >= flux[i + 1]) {
        onsets.add(i * fluxHopSamples);
        lastOnsetFrame = i;
      }
    }
    return onsets;
  }

  /// Corrélation à un lag donné (pour interpolation parabolique).
  static double _fluxAutocorrAt(List<double> flux, int lag) {
    if (lag <= 0 || lag >= flux.length) return 0;
    var c = 0.0;
    for (var i = 0; i < flux.length - lag; i++) {
      c += flux[i] * flux[i + lag];
    }
    return c;
  }

  /// Estime le BPM : autocorrélation du flux + interpolation parabolique du pic.
  static int _estimateBpm(List<int> onsetMs, List<double> fluxEnvelope, int sr) {
    if (fluxEnvelope.length > 64) {
      final minLag = (60 * sr / (fluxHopSamples * bpmMax)).round();
      final maxLag = (60 * sr / (fluxHopSamples * bpmMin)).round().clamp(minLag + 1, fluxEnvelope.length ~/ 2);
      var bestLag = minLag;
      var bestCorr = -1.0;
      for (var lag = minLag; lag < maxLag && lag < fluxEnvelope.length - lag; lag++) {
        final corr = _fluxAutocorrAt(fluxEnvelope, lag);
        if (corr > bestCorr) {
          bestCorr = corr;
          bestLag = lag;
        }
      }
      if (bestCorr > 0) {
        // Interpolation parabolique pour période sous-échantillon → BPM plus précis
        final l = bestLag > minLag ? _fluxAutocorrAt(fluxEnvelope, bestLag - 1) : bestCorr;
        final c = bestCorr;
        final r = bestLag < maxLag - 1 ? _fluxAutocorrAt(fluxEnvelope, bestLag + 1) : bestCorr;
        var peakLag = bestLag.toDouble();
        if (l < c && r < c) {
          final denom = l - 2 * c + r;
          if (denom.abs() > 1e-10) {
            final delta = 0.5 * (l - r) / denom;
            if (delta.abs() <= 1.0) peakLag = bestLag + delta;
          }
        }
        final periodMs = (peakLag * fluxHopSamples * 1000 / sr).round();
        if (periodMs >= 250 && periodMs <= 1200) {
          final bpmFromFlux = (60000 / periodMs).round().clamp(bpmMin, bpmMax);
          if (onsetMs.length < 3) return bpmFromFlux;
          // 2) Histogramme IOI comme avant
          final iois = <int>[];
          for (var i = 1; i < onsetMs.length; i++) {
            final d = onsetMs[i] - onsetMs[i - 1];
            if (d > 0 && d < 2000) iois.add(d);
          }
          if (iois.isEmpty) return bpmFromFlux;
          const bucketMs = 15;
          const maxIoi = 2000;
          final hist = List<int>.filled(maxIoi ~/ bucketMs + 1, 0);
          for (final ioi in iois) {
            hist[(ioi ~/ bucketMs).clamp(0, hist.length - 1)]++;
            final half = ioi ~/ 2;
            if (half >= 80 && half <= maxIoi) hist[(half ~/ bucketMs).clamp(0, hist.length - 1)]++;
          }
          var bestBucket = 1;
          for (var i = 0; i < hist.length; i++) {
            if (hist[i] > hist[bestBucket]) bestBucket = i;
          }
          var periodMsIoi = (bestBucket * bucketMs).clamp(250, 1200);
          final bpmFromIoi = (60000 / periodMsIoi).round().clamp(bpmMin, bpmMax);
          // Prendre le BPM le plus proche entre les deux (ou moyenne pondérée)
          if ((bpmFromFlux - bpmFromIoi).abs() <= 15) {
            return (bpmFromFlux + bpmFromIoi) ~/ 2;
          }
          return hist[bestBucket] >= 3 ? bpmFromIoi : bpmFromFlux;
        }
      }
    }
    if (onsetMs.length < 3) return bpmDefault;
    final iois = <int>[];
    for (var i = 1; i < onsetMs.length; i++) {
      final d = onsetMs[i] - onsetMs[i - 1];
      if (d > 0 && d < 2000) iois.add(d);
    }
    if (iois.isEmpty) return bpmDefault;
    const bucketMs = 15;
    const maxIoi = 2000;
    final hist = List<int>.filled(maxIoi ~/ bucketMs + 1, 0);
    for (final ioi in iois) {
      hist[(ioi ~/ bucketMs).clamp(0, hist.length - 1)]++;
      final half = ioi ~/ 2;
      if (half >= 80 && half <= maxIoi) hist[(half ~/ bucketMs).clamp(0, hist.length - 1)]++;
    }
    var bestBucket = 1;
    for (var i = 0; i < hist.length; i++) {
      if (hist[i] > hist[bestBucket]) bestBucket = i;
    }
    final periodMs = (bestBucket * bucketMs).clamp(250, 1200);
    return (60000 / periodMs).round().clamp(bpmMin, bpmMax);
  }

  /// Corrige les sauts d'octave : préfère la note à l'octave qui est la plus proche de la précédente.
  static double? _octaveCorrect(double? midi, double? prevMidi) {
    if (midi == null) return null;
    if (prevMidi == null) return midi;
    final candidates = [midi, midi + 12, midi - 12];
    var best = midi;
    var bestDist = (midi - prevMidi).abs();
    for (final c in candidates) {
      if (c < 20 || c > 100) continue;
      final d = (c - prevMidi).abs();
      if (d < bestDist) {
        bestDist = d;
        best = c;
      }
    }
    return best;
  }

  /// Analyse le fichier WAV et retourne une partition précise.
  static Future<ComposerScore?> analyzeRecording(String path) async {
    try {
      final result = await _readWavPcm(path);
      if (result == null) return null;
      final (samplesInt, sr) = result;
      if (samplesInt.length < sr ~/ 4) return null;

      // Chaîne avec compensation matériel bas de gamme
    final normalized = samplesInt.map((s) => s / 32768.0).toList();
    final filtered = _bandpass(normalized, sr);
    final winSamples = (sr * yinWindowMs / 1000).round();
    final stepSamples = (sr * yinStepMs / 1000).round();

    final noiseFloor = _estimateNoiseFloor(filtered, sr, winSamples, stepSamples);
    final silenceThreshold = (noiseFloor * 2.5).clamp(silenceRmsThresholdMin, silenceRmsThresholdMax);

    var processed = _autoGainAndSoftClip(filtered, sr, winSamples, stepSamples);
    processed = _despike(processed);
    var maxRmsPre = 0.0;
    for (var p = 0; p + winSamples <= processed.length; p += stepSamples) {
      final r = _rms(processed.sublist(p, p + winSamples));
      if (r > maxRmsPre) maxRmsPre = r;
    }
    final preEmphCoef = maxRmsPre < 0.08 ? 0.95 : preEmphasisCoef;
    final samples = _preEmphasis(processed, coef: preEmphCoef);

    // 1) Frames YIN : seuil adaptatif au bruit ; maintien du pitch si YIN échoue (micro faible)
    final frames = <({int timeMs, double? hz, double rms})>[];
    double? lastHz;
    var pitchHoldCount = 0;
    var pos = 0;
    while (pos + winSamples <= samples.length) {
      final window = List<double>.from(samples.sublist(pos, pos + winSamples));
      final rms = _rms(window);
      final timeMs = (pos * 1000 / sr).round();
      double? hz;
      if (rms >= silenceThreshold) {
        _applyHann(window);
        hz = _estimatePitchYin(window, sr);
        if (hz != null) {
          lastHz = hz;
          pitchHoldCount = 0;
        } else if (lastHz != null && pitchHoldCount < pitchHoldMaxFrames) {
          hz = lastHz;
          pitchHoldCount++;
        }
      } else {
        pitchHoldCount = pitchHoldMaxFrames;
      }
      frames.add((timeMs: timeMs, hz: hz, rms: rms));
      pos += stepSamples;
    }
    if (frames.length < 2) return null;

    // 2) Lissage pitch : médiane sur 5 frames + correction d'octave
    final smoothedMidi = <double?>[];
    for (var i = 0; i < frames.length; i++) {
      final hzList = <double>[];
      for (var j = i - 2; j <= i + 2; j++) {
        if (j >= 0 && j < frames.length && frames[j].hz != null) {
          hzList.add(frames[j].hz!);
        }
      }
      if (hzList.isEmpty) {
        smoothedMidi.add(null);
      } else {
        var midi = _frequencyToMidi(_median(hzList));
        final prev = i > 0 ? smoothedMidi[i - 1] : null;
        midi = _octaveCorrect(midi, prev)!;
        smoothedMidi.add(midi);
      }
    }

    // 3) Suppression des outliers : une frame différente entre deux identiques
    for (var i = 1; i < frames.length - 1; i++) {
      final prev = smoothedMidi[i - 1];
      final cur = smoothedMidi[i];
      final next = smoothedMidi[i + 1];
      if (cur == null) continue;
      if (prev != null && next != null) {
        final prevNote = prev.round();
        final nextNote = next.round();
        final curNote = cur.round();
        if (prevNote == nextNote && curNote != prevNote && (curNote - prevNote).abs() <= 2) {
          smoothedMidi[i] = prev;
        }
      }
    }

    // 4) Conversion en (noteIndex, octave) par frame avec regroupement 30 cents (même note si < 30 cents)
    final frameNotes = <(int noteIndex, int octave)?>[];
    double? prevMidiRounded;
    for (var i = 0; i < frames.length; i++) {
      final midi = smoothedMidi[i];
      if (midi == null) {
        frameNotes.add(null);
        prevMidiRounded = null;
        continue;
      }
      var midiToUse = midi.round().toDouble();
      if (prevMidiRounded != null && (midi - prevMidiRounded).abs() < sameNoteSemitones) {
        midiToUse = prevMidiRounded;
      } else {
        prevMidiRounded = midiToUse;
      }
      final midiRound = midiToUse.round();
      frameNotes.add(_midiRoundToNote(midiRound));
    }

    // 5) Segmentation : onsets par spectral flux + changements de hauteur
    final flux = _spectralFluxEnvelope(samples, sr);
    final onsetSamples = _fluxOnsetSamples(flux, sr);
    final onsetMs = onsetSamples.map((s) => (s * 1000 / sr).round()).toList();
    final bpm = _estimateBpm(onsetMs, flux, sr);

    final onsetAtFrame = <int>{0};
    for (final sampleIdx in onsetSamples) {
      final frameIndex = (sampleIdx / stepSamples).round().clamp(0, frames.length - 1);
      onsetAtFrame.add(frameIndex);
    }
    // Changement de note confirmé sur 2 frames (évite splits sur glitch d'une frame)
    for (var f = 1; f < frames.length; f++) {
      if (frameNotes[f] != frameNotes[f - 1] &&
          (f + 1 >= frames.length || frameNotes[f] == frameNotes[f + 1])) {
        onsetAtFrame.add(f);
      }
    }
    final sorted = onsetAtFrame.toList()..sort();
    final segmentStarts = <int>[sorted[0]];
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] > segmentStarts.last) segmentStarts.add(sorted[i]);
    }
    final segmentEnds = <int>[];
    for (var i = 0; i < segmentStarts.length; i++) {
      segmentEnds.add(i + 1 < segmentStarts.length ? segmentStarts[i + 1] : frames.length);
    }

    // 6) Une note par segment : hauteur = mode ; durée quantifiée sur grille BPM
    final notes = <ComposerNote>[];
    for (var seg = 0; seg < segmentStarts.length; seg++) {
      final start = segmentStarts[seg];
      final end = seg < segmentEnds.length ? segmentEnds[seg] : frames.length;
      if (end <= start) continue;

      // Hauteur = médiane du MIDI continu sur le segment (plus précis que le mode avec vibrato)
      final midiInSegment = <double>[];
      for (var f = start; f < end; f++) {
        final m = smoothedMidi[f];
        if (m != null) midiInSegment.add(m);
      }

      // Quantification rythmique : snap début/fin sur grille BPM puis durée
      final startMs = start * yinStepMs;
      final endMs = end * yinStepMs;
      final snappedStart = _snapToGridMs(startMs, bpm);
      final snappedEnd = _snapToGridMs(endMs, bpm);
      var durationMs = (snappedEnd - snappedStart).clamp(minNoteMs, 10000);
      if (durationMs < minNoteMs) durationMs = (end - start) * yinStepMs;

      if (midiInSegment.isEmpty) {
        if (durationMs >= minNoteMs ~/ 2 && (notes.isEmpty || !notes.last.isRest)) {
          final (dur, dotted) = _quantizeDurationMs(durationMs, bpm);
          notes.add(ComposerNote(duration: dur, isRest: true, dotted: dotted));
        }
        continue;
      }

      // Hauteur = médiane du MIDI continu puis arrondi (précision supérieure au mode avec vibrato)
      final medianMidi = _median(midiInSegment);
      final midiRound = medianMidi.round().clamp(24, 84); // plage raisonnable
      final noteIndex = (midiRound % 12).clamp(0, 11);
      final octave = ((midiRound ~/ 12) - 2).clamp(1, 3);

      if (durationMs >= minNoteMs) {
        final (dur, dotted) = _quantizeDurationMs(durationMs, bpm);
        notes.add(ComposerNote(
          duration: dur,
          noteIndex: noteIndex,
          octave: octave.clamp(1, 3),
          dotted: dotted,
        ));
      } else if (notes.isNotEmpty && !notes.last.isRest) {
        final last = notes.last;
        if (last.noteIndex == noteIndex && last.octave == octave) {
          final lastDurMs = (60000.0 / bpm * (4.0 / last.duration) * last.durationMultiplier * 1000).round();
          final (dur, dotted) = _quantizeDurationMs(lastDurMs + durationMs, bpm);
          notes[notes.length - 1] = last.copyWith(duration: dur, dotted: dotted);
        } else {
          final (dur, _) = _quantizeDurationMs(max(durationMs, minNoteMs), bpm);
          notes.add(ComposerNote(duration: dur, noteIndex: noteIndex, octave: octave.clamp(1, 3)));
        }
      } else {
        final (dur, _) = _quantizeDurationMs(max(durationMs, minNoteMs), bpm);
        notes.add(ComposerNote(duration: dur, noteIndex: noteIndex, octave: octave.clamp(1, 3)));
      }
    }

    // 7) Fusion silences consécutifs
    var merged = <ComposerNote>[];
    for (final n in notes) {
      if (n.isRest && merged.isNotEmpty && merged.last.isRest) {
        final last = merged.last;
        final lastMs = (60000.0 / bpm * (4.0 / last.duration) * last.durationMultiplier * 1000).round();
        final curMs = (60000.0 / bpm * (4.0 / n.duration) * n.durationMultiplier * 1000).round();
        final (dur, dotted) = _quantizeDurationMs(lastMs + curMs, bpm);
        merged[merged.length - 1] = ComposerNote(duration: dur, isRest: true, dotted: dotted);
      } else {
        merged.add(n);
      }
    }

    // 8) Legato : fusion des notes identiques consécutives (même hauteur)
    final legato = <ComposerNote>[];
    for (final n in merged) {
      if (n.isRest) {
        legato.add(n);
        continue;
      }
      if (legato.isNotEmpty && !legato.last.isRest &&
          legato.last.noteIndex == n.noteIndex && legato.last.octave == n.octave) {
        final last = legato.removeLast();
        final lastMs = (60000.0 / bpm * (4.0 / last.duration) * last.durationMultiplier * 1000).round();
        final curMs = (60000.0 / bpm * (4.0 / n.duration) * n.durationMultiplier * 1000).round();
        final (dur, dotted) = _quantizeDurationMs(lastMs + curMs, bpm);
        legato.add(last.copyWith(duration: dur, dotted: dotted));
      } else {
        legato.add(n);
      }
    }
    merged = legato;

    // 9) Silences très courts (< ~50 ms) : absorber dans la note précédente
    const minRestMs = 55;
    final finalNotes = <ComposerNote>[];
    for (var i = 0; i < merged.length; i++) {
      final n = merged[i];
      if (!n.isRest) {
        finalNotes.add(n);
        continue;
      }
      final restMs = (60000.0 / bpm * (4.0 / n.duration) * n.durationMultiplier * 1000).round();
      if (restMs < minRestMs && finalNotes.isNotEmpty && !finalNotes.last.isRest) {
        final last = finalNotes.removeLast();
        final lastMs = (60000.0 / bpm * (4.0 / last.duration) * last.durationMultiplier * 1000).round();
        final (dur, dotted) = _quantizeDurationMs(lastMs + restMs, bpm);
        finalNotes.add(last.copyWith(duration: dur, dotted: dotted));
      } else {
        finalNotes.add(n);
      }
    }

    if (finalNotes.isEmpty) return null;
    return ComposerScore(voices: [finalNotes], bpm: bpm);
    } catch (e, st) {
      AppLogger.error('HumToMelodyService.analyzeRecording', e, st);
      return null;
    }
  }
}
