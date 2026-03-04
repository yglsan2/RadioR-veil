/// Constantes globales — MeloClock.
///
/// Clés de stockage (SharedPreferences), bornes des paramètres (fenêtre Smart Wake,
/// fade, ID natif) et couleurs legacy. Pour le thème visuel, préférer [AppTheme].
class AppConstants {
  AppConstants._();

  /// Clé liste des réveils (JSON).
  static const String keyAlarms = 'smart_wake_alarms';
  /// Clé prochain ID natif (int).
  static const String keyNextNativeId = 'smart_wake_next_native_id';
  /// Clé « permissions déjà demandées » (bool).
  static const String keyPermissionsAsked = 'smart_wake_permissions_asked';
  /// Consentement RGPD / politique de confidentialité vu au premier lancement (bool).
  static const String keyPrivacyConsentSeen = 'smart_wake_privacy_consent_seen';
  /// Explication utilisation du micro déjà affichée (bool).
  static const String keyMicroPermissionExplained = 'smart_wake_micro_explained';
  /// Explication caméra déjà affichée (bool).
  static const String keyCameraPermissionExplained = 'smart_wake_camera_explained';
  static const String keyStats = 'smart_wake_stats';
  /// Clé mode Premium (bool).
  static const String keyPremiumEnabled = 'smart_wake_premium';
  /// ID produit in-app (déblocage Premium permanent). À créer dans Google Play Console.
  static const String iapProductIdPremium = 'smart_wake_premium_unlock';
  /// Clé groupes d'alarmes (JSON).
  static const String keyAlarmGroups = 'smart_wake_alarm_groups';
  /// Clé heure du coucher (HH:mm ou null).
  static const String keyBedtime = 'smart_wake_bedtime';
  /// Clé fond d'écran personnalisé (chemin fichier).
  static const String keyCustomBackground = 'smart_wake_custom_background';
  /// Clé date de naissance (ISO 8601) pour l'horoscope.
  static const String keyBirthDate = 'smart_wake_birth_date';
  /// Clé latitude pour la météo (double).
  static const String keyWeatherLat = 'smart_wake_weather_lat';
  /// Clé longitude pour la météo (double).
  static const String keyWeatherLon = 'smart_wake_weather_lon';
  /// Clé nom de la ville pour la météo (affichage).
  static const String keyWeatherCityName = 'smart_wake_weather_city_name';
  /// Type de destination trajet : school, university, work.
  static const String keyDestinationType = 'smart_wake_destination_type';
  /// Adresse de destination (école/fac/travail selon le type).
  static const String keyDestinationAddress = 'smart_wake_destination_address';
  /// Adresse de départ (optionnel, sinon position actuelle).
  static const String keyHomeAddress = 'smart_wake_home_address';
  /// Liste des rendez-vous (JSON array).
  static const String keyAppointments = 'smart_wake_appointments';
  /// Thème d'affichage (Premium) : nuit_douce, bleu_aurore, clair.
  static const String keyThemeId = 'smart_wake_theme_id';
  /// Sons de boutons (clic / glissé) activés (bool).
  static const String keySoundFeedbackEnabled = 'smart_wake_sound_feedback';
  /// Afficher l'horoscope du jour dans la carte du jour (bool, optionnel).
  static const String keyHoroscopeEnabled = 'smart_wake_horoscope_enabled';

  /// Version gratuite : nombre max de réveils (app simple = 1 seul).
  static const int maxAlarmsFree = 1;
  /// Version gratuite : réveil optimal désactivé (0 = réservé à MeloClock Premium).
  static const int maxSmartWakeMinutesFree = 0;

  /// Fenêtre Smart Wake min (0 = désactivé).
  static const int smartWakeWindowMin = 0;
  static const int smartWakeWindowMax = 90;
  static const int fadeInSecondsMin = 5;
  static const int fadeInSecondsMax = 120;
  /// Offset pour les ID des alarmes « aube » (dawnNativeId = nativeId + dawnNativeIdOffset).
  static const int dawnNativeIdOffset = 50000;
  static const int nativeIdMin = 1;
  static const int nativeIdMax = 0x7FFFFFFF;

  /// Couleur primaire (legacy, préférer [AppTheme.primary]).
  static const int colorPrimary = 0xFFB8860B;
  static const int colorSurfaceDark = 0xFF0D0D12;
  static const int colorSurfaceMid = 0xFF1A1A24;
}
