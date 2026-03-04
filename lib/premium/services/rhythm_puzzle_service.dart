import 'dart:math';

/// Génère et valide un mini puzzle rythmique (4 temps).
class RhythmPuzzleService {
  static const int beatCount = 4;
  static const int toleranceMs = 350;

  final List<int> _pattern = [];
  final List<int> _taps = [];
  DateTime? _firstTapTime;

  List<int> get pattern => List.unmodifiable(_pattern);

  /// Génère un motif aléatoire (intervalles en ms entre les temps).
  void generate([int bpm = 90]) {
    final random = Random();
    final interval = (60000 / bpm).round();
    _pattern.clear();
    for (var i = 0; i < beatCount - 1; i++) {
      _pattern.add(interval + (random.nextInt(80) - 40));
    }
    _taps.clear();
    _firstTapTime = null;
  }

  /// Enregistre un tap. Retourne true si le puzzle est réussi.
  bool tap() {
    final now = DateTime.now();
    _taps.add(now.millisecondsSinceEpoch);
    _firstTapTime ??= now;

    if (_taps.length < beatCount) return false;

    final intervals = <int>[];
    for (var i = 1; i < _taps.length; i++) {
      intervals.add(_taps[i] - _taps[i - 1]);
    }

    if (intervals.length != _pattern.length) return false;

    for (var i = 0; i < intervals.length; i++) {
      final expected = _pattern[i];
      if ((intervals[i] - expected).abs() > toleranceMs) return false;
    }
    return true;
  }

  void reset() {
    _taps.clear();
    _firstTapTime = null;
  }

  /// Durée attendue entre les temps (pour affichage).
  int get expectedIntervalMs => _pattern.isNotEmpty ? _pattern.first : 500;

  int get tapsCount => _taps.length;
}
