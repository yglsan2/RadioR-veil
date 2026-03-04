import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../core/app_logger.dart';
import '../models/composer_note.dart';
import '../models/composer_score.dart';

/// Rend une partition en PCM 16-bit mono (ou mix polyphonique) puis en WAV.
/// Optimisé pour sonnerie type téléphone : phase continue, enveloppe douce, léger 2e harmonique.
class ComposerWavRenderer {
  ComposerWavRenderer._();

  static const int sampleRate = 44100;
  static const double _a4 = 440.0;

  /// Amplitude fondamentale (sonnerie claire).
  static const double _gainFundamental = 0.32;
  /// Léger 2e harmonique pour timbre type sonnerie téléphone.
  static const double _gainSecondHarmonic = 0.08;

  /// Calcule la fréquence en Hz pour une note (noteIndex 0-11, octave 1-3).
  static double _frequency(int noteIndex, int octave) {
    final midi = (octave + 2) * 12 + (noteIndex % 12);
    return _a4 * pow(2, (midi - 69) / 12);
  }

  /// Durée en secondes d'une note pour un BPM donné.
  static double _noteDurationSeconds(ComposerNote n, int bpm) {
    final quarterSeconds = 60.0 / bpm;
    return quarterSeconds * (4.0 / n.duration) * n.durationMultiplier;
  }

  /// Enveloppe ADSR courte : attaque linéaire, release exponentielle (sonnerie naturelle).
  static double _envelope(int i, int total) {
    const attackSamples = 150;
    const releaseSamples = 550;
    if (total <= attackSamples + releaseSamples) {
      return 1.0;
    }
    if (i < attackSamples) {
      return i / attackSamples;
    }
    if (i > total - releaseSamples) {
      final t = (total - 1 - i) / (releaseSamples - 1);
      return exp(-2.5 * (1 - t)); // Release exponentielle, pas de clic
    }
    return 1.0;
  }

  /// Génère les samples PCM 16-bit pour une seule voix (mono).
  /// Phase continue note à note pour éviter tout clic ; timbre avec 2e harmonique.
  static List<int> _voiceToPcm(List<ComposerNote> voice, int bpm) {
    final samples = <int>[];
    var phase = 0.0; // Phase continue entre les notes
    for (final note in voice) {
      final secs = _noteDurationSeconds(note, bpm);
      final numSamples = (sampleRate * secs).round();
      if (note.isRest) {
        for (var i = 0; i < numSamples; i++) {
          samples.add(0);
        }
        continue;
      }
      final freq = _frequency(note.noteIndex, note.octave);
      final omega = 2 * pi * freq / sampleRate;
      for (var i = 0; i < numSamples; i++) {
        final env = _envelope(i, numSamples);
        final t = phase + omega * i;
        final fundamental = sin(t) * _gainFundamental;
        final secondH = sin(2 * t) * _gainSecondHarmonic;
        final sample = (fundamental + secondH) * env;
        final int16 = (sample * 32767).round().clamp(-32768, 32767);
        samples.add(int16);
      }
      phase += omega * numSamples;
      phase = phase % (2 * pi);
    }
    return samples;
  }

  /// Mélange plusieurs listes de samples (même longueur, padding avec 0).
  static List<int> _mixVoices(List<List<int>> voiceSamples) {
    if (voiceSamples.isEmpty) return [];
    if (voiceSamples.length == 1) return voiceSamples.first;
    int maxLen = 0;
    for (final v in voiceSamples) {
      if (v.length > maxLen) maxLen = v.length;
    }
    final mixed = List<int>.filled(maxLen, 0);
    for (final v in voiceSamples) {
      for (var i = 0; i < v.length; i++) {
        mixed[i] = (mixed[i] + v[i]).clamp(-32768, 32767);
      }
    }
    // Réduire le volume pour éviter le clipping
    final scale = 1.0 / sqrt(voiceSamples.length);
    for (var i = 0; i < mixed.length; i++) {
      mixed[i] = (mixed[i] * scale).round().clamp(-32768, 32767);
    }
    return mixed;
  }

  /// Rend la partition en bytes WAV (44 bytes header + PCM).
  static Uint8List scoreToWav(ComposerScore score) {
    List<List<int>> pcmVoices = [];
    for (final voice in score.voices) {
      if (voice.isNotEmpty) {
        pcmVoices.add(_voiceToPcm(voice, score.bpm));
      }
    }
    if (pcmVoices.isEmpty) {
      pcmVoices.add([0]);
    }
    final pcm = _mixVoices(pcmVoices);
    return _pcmToWav(pcm);
  }

  static Uint8List _pcmToWav(List<int> pcmSamples) {
    final numChannels = 1;
    final bitsPerSample = 16;
    final byteRate = sampleRate * numChannels * (bitsPerSample >> 3);
    final dataSize = pcmSamples.length * 2;
    final fileSize = 36 + dataSize;

    final out = ByteData(44 + dataSize);
    var o = 0;

    void write(List<int> bytes) {
      for (var i = 0; i < bytes.length; i++) {
        out.setUint8(o++, bytes[i]);
      }
    }

    write([0x52, 0x49, 0x46, 0x46]); // "RIFF"
    out.setUint32(o, fileSize, Endian.little);
    o += 4;
    write([0x57, 0x41, 0x56, 0x45]); // "WAVE"
    write([0x66, 0x6d, 0x74, 0x20]); // "fmt "
    out.setUint32(o, 16, Endian.little);
    o += 4;
    out.setUint16(o, 1, Endian.little);
    o += 2; // PCM
    out.setUint16(o, numChannels, Endian.little);
    o += 2;
    out.setUint32(o, sampleRate, Endian.little);
    o += 4;
    out.setUint32(o, byteRate, Endian.little);
    o += 4;
    out.setUint16(o, (numChannels * bitsPerSample) >> 3, Endian.little);
    o += 2;
    out.setUint16(o, bitsPerSample, Endian.little);
    o += 2;
    write([0x64, 0x61, 0x74, 0x61]); // "data"
    out.setUint32(o, dataSize, Endian.little);
    o += 4;
    for (final s in pcmSamples) {
      out.setInt16(o, s.clamp(-32768, 32767), Endian.little);
      o += 2;
    }

    return out.buffer.asUint8List();
  }

  /// Écrit les bytes WAV dans un fichier et retourne le chemin.
  static Future<String?> renderToFile(ComposerScore score, String filePath) async {
    try {
      final wav = scoreToWav(score);
      final file = File(filePath);
      await file.writeAsBytes(wav);
      AppLogger.info('ComposerWavRenderer', 'Rendu WAV: $filePath');
      return filePath;
    } catch (e, st) {
      AppLogger.error('ComposerWavRenderer.renderToFile failed', e, st);
      return null;
    }
  }
}
