import 'dart:math';

/// Profil musical adaptatif (Premium) : jour calme / chargé / week-end.
enum WakeMood {
  calm,
  busy,
  weekend,
}

/// Service de sélection adaptative du son et du tempo (Premium).
/// Sans moteur MIDI complet : sélection d'asset + vitesse de lecture.
class AdaptiveMusicService {
  static WakeMood moodFromDateTime(DateTime dateTime) {
    final weekday = dateTime.weekday;
    if (weekday == DateTime.saturday || weekday == DateTime.sunday) {
      return WakeMood.weekend;
    }
    return WakeMood.calm;
  }

  static WakeMood moodFromAgendaLoad(bool isBusy) {
    return isBusy ? WakeMood.busy : WakeMood.calm;
  }

  /// BPM cible selon l'humeur.
  static int bpmForMood(WakeMood mood) {
    switch (mood) {
      case WakeMood.calm:
        return 72;
      case WakeMood.busy:
        return 110;
      case WakeMood.weekend:
        return 88;
    }
  }

  /// Vitesse de lecture (1.0 = normal) pour approcher le BPM cible avec une piste de base.
  static double playbackSpeedForMood(WakeMood mood, {int baseBpm = 90}) {
    final target = bpmForMood(mood);
    return target / baseBpm;
  }

  /// Variation quotidienne (graine date) pour légère différence chaque matin.
  static double dailyVariation(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final r = Random(seed);
    return 0.92 + r.nextDouble() * 0.16;
  }

  /// Chemin asset suggéré selon l'humeur (à faire correspondre à vos assets).
  static String? suggestedAssetForMood(WakeMood mood) {
    switch (mood) {
      case WakeMood.calm:
        return 'assets/sounds/morning.mp3';
      case WakeMood.busy:
        return 'assets/sounds/piano.mp3';
      case WakeMood.weekend:
        return 'assets/sounds/nature.mp3';
    }
  }
}
