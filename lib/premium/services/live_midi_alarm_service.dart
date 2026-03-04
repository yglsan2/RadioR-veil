import 'dart:async';
import '../../core/app_logger.dart';

/// Réveil musical MIDI en temps réel (Premium).
///
/// Stub lorsque [flutter_midi_engine] n'est pas disponible (Dart < 3.10.3).
/// Réactiver le package et l'implémentation réelle après `flutter upgrade`.
class LiveMidiAlarmService {
  LiveMidiAlarmService();

  bool _running = false;
  bool _loaded = false;

  static const String defaultSoundfontPath = 'assets/soundfonts/piano.sf2';

  Future<bool> loadSoundfont([String path = defaultSoundfontPath]) async {
    if (_loaded) return true;
    _loaded = true;
    AppLogger.debug('LiveMidiAlarmService', 'Stub: soundfont non chargé (Dart 3.10.3+ requis pour MIDI)');
    return true;
  }

  Future<void> start() async {
    if (_running) return;
    _running = true;
    AppLogger.debug('LiveMidiAlarmService', 'Stub: réveil MIDI démarré (sans son)');
  }

  Future<void> stop() async {
    _running = false;
  }
}
