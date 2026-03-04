import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';

/// Estime l'agitation (mouvement) pour fenêtre de réveil optimale (Premium).
/// Utilise l'accéléromètre : variance sur une fenêtre = niveau de mouvement.
class BiometricWakeService {
  static const int windowMs = 5000;
  static const int sampleIntervalMs = 500;

  final List<double> _magnitudes = [];
  StreamSubscription<AccelerometerEvent>? _sub;
  bool _running = false;

  bool get isRunning => _running;

  /// Démarre l'écoute des mouvements. [onMovementLevel] reçoit 0.0 (calme) à 1.0 (agité).
  void start(void Function(double level) onMovementLevel) {
    if (_running) return;
    _running = true;
    _magnitudes.clear();

    _sub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: sampleIntervalMs),
    ).listen((event) {
      final mag = (event.x * event.x + event.y * event.y + event.z * event.z) * 0.5;
      _magnitudes.add(mag);
      while (_magnitudes.length > windowMs / sampleIntervalMs) {
        _magnitudes.removeAt(0);
      }
      if (_magnitudes.length < 5) return;

      double sum = 0, sumSq = 0;
      for (final m in _magnitudes) {
        sum += m;
        sumSq += m * m;
      }
      final mean = sum / _magnitudes.length;
      final variance = (sumSq / _magnitudes.length) - (mean * mean);
      final level = (variance.clamp(0.0, 2.0) / 2.0);
      onMovementLevel(level);
    });
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _running = false;
  }
}
