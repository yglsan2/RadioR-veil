import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import '../core/app_logger.dart';

/// Service de préécoute des sonneries (asset ou fichier local).
/// Utilise [just_audio] pour lire un extrait sans affecter l'alarme.
/// Configure la session audio (PC/Linux, Android, etc.) pour que le son sorte bien.
class RingtonePreviewService {
  RingtonePreviewService._();
  static final RingtonePreviewService instance = RingtonePreviewService._();

  final AudioPlayer _player = AudioPlayer();
  Timer? _autoStopTimer;
  StreamSubscription<PlayerState>? _stateSub;
  bool _sessionConfigured = false;

  Future<void> _ensureSession() async {
    if (_sessionConfigured) return;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      await session.setActive(true);
      _sessionConfigured = true;
    } catch (_) {}
  }

  /// Chemin actuellement en lecture, ou null si aucune préécoute. Écoutez pour mettre à jour l'UI.
  ValueNotifier<String?> get currentPathNotifier => _currentPathNotifier;
  final ValueNotifier<String?> _currentPathNotifier = ValueNotifier<String?>(null);

  /// True si une lecture est en cours.
  ValueNotifier<bool> get isPlayingNotifier => _isPlayingNotifier;
  final ValueNotifier<bool> _isPlayingNotifier = ValueNotifier<bool>(false);

  /// Lance la préécoute pour [path] (asset ou chemin fichier).
  /// Si [path] est null, n'effectue aucune action.
  /// Arrête toute lecture en cours puis joue jusqu'à [maxDuration] (défaut 8 s).
  Future<void> play(String? path, {Duration maxDuration = const Duration(seconds: 8)}) async {
    if (path == null || path.isEmpty) return;
    await stop();
    await _ensureSession();
    _currentPathNotifier.value = path;
    _isPlayingNotifier.value = true;
    try {
      if (path.startsWith('assets/')) {
        try {
          await _player.setAsset(path);
        } catch (_) {
          // Fichier absent (ex. assets/sounds/ non rempli) : fallback son du package alarm
          await _player.setAsset('assets/not_blank.mp3', package: 'alarm');
        }
      } else {
        await _player.setFilePath(path);
      }
      _stateSub?.cancel();
      _stateSub = _player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed ||
            state.processingState == ProcessingState.idle) {
          _autoStopTimer?.cancel();
          _currentPathNotifier.value = null;
          _isPlayingNotifier.value = false;
        }
      });
      _player.play();
      _autoStopTimer?.cancel();
      _autoStopTimer = Timer(maxDuration, () {
        stop();
      });
    } catch (e, st) {
      AppLogger.warning('RingtonePreviewService.play', e);
      AppLogger.debug('play stack', st);
      _currentPathNotifier.value = null;
      _isPlayingNotifier.value = false;
      _stateSub?.cancel();
      _stateSub = null;
      rethrow;
    }
  }

  /// Arrête la préécoute en cours.
  Future<void> stop() async {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    _stateSub?.cancel();
    _stateSub = null;
    _currentPathNotifier.value = null;
    _isPlayingNotifier.value = false;
    try {
      await _player.stop();
      await _player.seek(Duration.zero);
    } catch (_) {}
  }

  /// Libère le lecteur. À appeler si besoin en fin de vie de l'app.
  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}
