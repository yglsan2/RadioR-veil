import 'dart:io';
import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../core/app_logger.dart';
import '../services/settings_service.dart';

import '../core/platform_check_stub.dart' if (dart.library.io) '../core/platform_check_io.dart' as platform;

/// Sons doux pour retours tactiles : clic (boutons) et glissé (sliders).
/// Génère des WAV zen en code (pas d’assets externes).
class SoundFeedbackService {
  SoundFeedbackService._();

  static const int _sampleRate = 44100;
  static AudioPlayer? _player;
  static String? _clickPath;
  static String? _slidePath;
  static DateTime _lastSlideTime = DateTime(0);
  static const _slideThrottleMs = 120;
  static bool _sessionConfigured = false;

  static Future<void> _ensureSession() async {
    if (_sessionConfigured) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      await session.setActive(true);
      _sessionConfigured = true;
    } catch (e) {
      AppLogger.debug('SoundFeedbackService audio session', e);
    }
  }

  static AudioPlayer get _audioPlayer {
    _player ??= AudioPlayer();
    return _player!;
  }

  static Future<String?> _getClickPath() async {
    if (_clickPath != null) return _clickPath;
    try {
      final dir = await getTemporaryDirectory();
      _clickPath = '${dir.path}/meloclock_click.wav';
      final bytes = _generateClickWav();
      await File(_clickPath!).writeAsBytes(bytes);
      return _clickPath;
    } catch (e, st) {
      AppLogger.warning('SoundFeedbackService click path', e);
      AppLogger.debug('SoundFeedbackService click stack', st);
      return null;
    }
  }

  static Future<String?> _getSlidePath() async {
    if (_slidePath != null) return _slidePath;
    try {
      final dir = await getTemporaryDirectory();
      _slidePath = '${dir.path}/meloclock_slide.wav';
      final bytes = _generateSlideWav();
      await File(_slidePath!).writeAsBytes(bytes);
      return _slidePath;
    } catch (e, st) {
      AppLogger.warning('SoundFeedbackService slide path', e);
      AppLogger.debug('SoundFeedbackService slide stack', st);
      return null;
    }
  }

  /// Clic doux ~60 ms, 660 Hz, enveloppe décroissante.
  static Uint8List _generateClickWav() {
    const durationSec = 0.06;
    const freq = 660.0;
    const gain = 0.12;
    final numSamples = (durationSec * _sampleRate).round();
    final pcm = <int>[];
    final omega = 2 * pi * freq / _sampleRate;
    for (var i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final env = exp(-4 * t);
      final sample = sin(omega * i) * gain * env;
      pcm.add((sample * 32767).round().clamp(-32768, 32767));
    }
    return _pcmToWav(pcm);
  }

  /// Glissé doux ~100 ms, montée 400 → 520 Hz, enveloppe douce.
  static Uint8List _generateSlideWav() {
    const durationSec = 0.10;
    const f0 = 400.0;
    const f1 = 520.0;
    const gain = 0.08;
    final numSamples = (durationSec * _sampleRate).round();
    final pcm = <int>[];
    var phase = 0.0;
    for (var i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final freq = f0 + (f1 - f0) * t;
      final omega = 2 * pi * freq / _sampleRate;
      phase += omega;
      final env = exp(-3.5 * t);
      final sample = sin(phase) * gain * env;
      pcm.add((sample * 32767).round().clamp(-32768, 32767));
    }
    return _pcmToWav(pcm);
  }

  static Uint8List _pcmToWav(List<int> pcm) {
    const numChannels = 1;
    const bitsPerSample = 16;
    final byteRate = _sampleRate * numChannels * (bitsPerSample >> 3);
    final dataSize = pcm.length * 2;
    final fileSize = 36 + dataSize;
    final out = ByteData(44 + dataSize);
    var o = 0;
    void write(List<int> bytes) {
      for (var i = 0; i < bytes.length; i++) {
        out.setUint8(o++, bytes[i]);
      }
    }
    write([0x52, 0x49, 0x46, 0x46]);
    out.setUint32(o, fileSize, Endian.little);
    o += 4;
    write([0x57, 0x41, 0x56, 0x45]);
    write([0x66, 0x6d, 0x74, 0x20]);
    out.setUint32(o, 16, Endian.little);
    o += 4;
    out.setUint16(o, 1, Endian.little);
    o += 2;
    out.setUint16(o, numChannels, Endian.little);
    o += 2;
    out.setUint32(o, _sampleRate, Endian.little);
    o += 4;
    out.setUint32(o, byteRate, Endian.little);
    o += 4;
    out.setUint16(o, (numChannels * bitsPerSample) >> 3, Endian.little);
    o += 2;
    out.setUint16(o, bitsPerSample, Endian.little);
    o += 2;
    write([0x64, 0x61, 0x74, 0x61]);
    out.setUint32(o, dataSize, Endian.little);
    o += 4;
    for (final s in pcm) {
      out.setInt16(o, s.clamp(-32768, 32767), Endian.little);
      o += 2;
    }
    return out.buffer.asUint8List();
  }

  /// Joue le son de clic si l’option est activée (ne bloque pas).
  static void maybePlayClick() {
    _playIfEnabled(_getClickPath());
  }

  /// Joue le son de glissé si l’option est activée, avec throttle.
  static void maybePlaySlide() {
    final now = DateTime.now();
    if (now.difference(_lastSlideTime).inMilliseconds < _slideThrottleMs) return;
    _lastSlideTime = now;
    _playIfEnabled(_getSlidePath());
  }

  static void _playIfEnabled(Future<String?> pathFuture) async {
    try {
      if (kIsWeb) return;
      if (platform.isLinuxPlatform) {
        // Sur Linux, MediaKit peut ne pas être initialisé (dépendances manquantes) :
        // éviter de lancer la lecture pour ne pas lever d'exception non rattrapée.
        return;
      }
      final enabled = await SettingsService.getSoundFeedbackEnabled();
      if (!enabled) return;
      final path = await pathFuture;
      if (path == null) return;
      await _ensureSession();
      await _audioPlayer.stop();
      await _audioPlayer.setFilePath(path);
      await _audioPlayer.seek(Duration.zero);
      await _audioPlayer.play();
    } catch (e, st) {
      AppLogger.warning('SoundFeedbackService play', e);
      AppLogger.debug('SoundFeedbackService play stack', st);
    }
  }
}
