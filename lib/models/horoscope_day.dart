/// Horoscope du jour : thème astral (intro) + Amour, Santé, Travail.
///
/// Généré localement à partir de la date et du signe pour une variété
/// sans répétition sur au moins un an.
class HoroscopeDay {
  const HoroscopeDay({
    required this.themeIntro,
    required this.love,
    required this.health,
    required this.work,
  });

  /// Phrase d'accroche du thème du jour (positions des astres, ambiance).
  final String themeIntro;

  /// Section Amour.
  final String love;

  /// Section Santé.
  final String health;

  /// Section Travail.
  final String work;

  /// Texte plat pour affichage legacy (une seule zone).
  String get asSingleText =>
      '$themeIntro\n\nAmour : $love\n\nSanté : $health\n\nTravail : $work';
}
