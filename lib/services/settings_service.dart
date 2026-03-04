import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_logger.dart';
import '../core/constants.dart';

/// Réglages globaux de l'application (SharedPreferences).
///
/// Gère : heure du coucher (mode nuit), fond d'écran personnalisé,
/// date de naissance (horoscope), position météo, type et adresses de trajet,
/// liste des rendez-vous. Toutes les erreurs sont loguées ; les getters
/// retournent une valeur par défaut ou null en cas d'échec.
class SettingsService {
  /// Heure du coucher (HH:mm) ou null si désactivé.
  static Future<String?> getBedtime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyBedtime);
    } catch (e) {
      AppLogger.warning('getBedtime failed', e);
      return null;
    }
  }

  static Future<void> setBedtime(String? time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (time == null || time.isEmpty) {
        await prefs.remove(AppConstants.keyBedtime);
      } else {
        await prefs.setString(AppConstants.keyBedtime, time);
      }
    } catch (e) {
      AppLogger.warning('setBedtime failed', e);
    }
  }

  /// Chemin du fond d'écran personnalisé (fichier image).
  static Future<String?> getCustomBackgroundPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyCustomBackground);
    } catch (e) {
      AppLogger.warning('getCustomBackgroundPath failed', e);
      return null;
    }
  }

  static Future<void> setCustomBackgroundPath(String? path) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (path == null || path.isEmpty) {
        await prefs.remove(AppConstants.keyCustomBackground);
      } else {
        await prefs.setString(AppConstants.keyCustomBackground, path);
      }
    } catch (e) {
      AppLogger.warning('setCustomBackgroundPath failed', e);
    }
  }

  /// Date de naissance (ISO 8601) pour l'horoscope du jour.
  static Future<String?> getBirthDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyBirthDate);
    } catch (e) {
      AppLogger.warning('getBirthDate failed', e);
      return null;
    }
  }

  static Future<void> setBirthDate(String? isoDate) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (isoDate == null || isoDate.isEmpty) {
        await prefs.remove(AppConstants.keyBirthDate);
      } else {
        await prefs.setString(AppConstants.keyBirthDate, isoDate);
      }
    } catch (e) {
      AppLogger.warning('setBirthDate failed', e);
    }
  }

  /// Position pour la météo (défaut Paris).
  static Future<double> getWeatherLat() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(AppConstants.keyWeatherLat) ?? 48.8566;
    } catch (e) {
      AppLogger.warning('getWeatherLat failed', e);
      return 48.8566;
    }
  }

  static Future<double> getWeatherLon() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(AppConstants.keyWeatherLon) ?? 2.3522;
    } catch (e) {
      AppLogger.warning('getWeatherLon failed', e);
      return 2.3522;
    }
  }

  static Future<void> setWeatherLocation(double lat, double lon) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(AppConstants.keyWeatherLat, lat);
      await prefs.setDouble(AppConstants.keyWeatherLon, lon);
    } catch (e) {
      AppLogger.warning('setWeatherLocation failed', e);
    }
  }

  /// Nom de la ville pour la météo (affichage uniquement).
  static Future<String?> getWeatherCityName() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyWeatherCityName);
    } catch (e) {
      AppLogger.warning('getWeatherCityName failed', e);
      return null;
    }
  }

  static Future<void> setWeatherCityName(String? name) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (name == null || name.isEmpty) {
        await prefs.remove(AppConstants.keyWeatherCityName);
      } else {
        await prefs.setString(AppConstants.keyWeatherCityName, name);
      }
    } catch (e) {
      AppLogger.warning('setWeatherCityName failed', e);
    }
  }

  /// Enregistre position + nom de ville pour la météo.
  static Future<void> setWeatherLocationWithName(double lat, double lon, String? cityName) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(AppConstants.keyWeatherLat, lat);
      await prefs.setDouble(AppConstants.keyWeatherLon, lon);
      if (cityName == null || cityName.isEmpty) {
        await prefs.remove(AppConstants.keyWeatherCityName);
      } else {
        await prefs.setString(AppConstants.keyWeatherCityName, cityName);
      }
    } catch (e) {
      AppLogger.warning('setWeatherLocationWithName failed', e);
    }
  }

  /// Type de destination : school, university, work.
  static Future<String?> getDestinationType() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyDestinationType);
    } catch (e) {
      AppLogger.warning('getDestinationType failed', e);
      return null;
    }
  }

  static Future<void> setDestinationType(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove(AppConstants.keyDestinationType);
      } else {
        await prefs.setString(AppConstants.keyDestinationType, value);
      }
    } catch (e) {
      AppLogger.warning('setDestinationType failed', e);
    }
  }

  /// Adresse de destination (école, fac ou travail).
  static Future<String?> getDestinationAddress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyDestinationAddress);
    } catch (e) {
      AppLogger.warning('getDestinationAddress failed', e);
      return null;
    }
  }

  static Future<void> setDestinationAddress(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove(AppConstants.keyDestinationAddress);
      } else {
        await prefs.setString(AppConstants.keyDestinationAddress, value);
      }
    } catch (e) {
      AppLogger.warning('setDestinationAddress failed', e);
    }
  }

  /// Adresse de départ (optionnel).
  static Future<String?> getHomeAddress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyHomeAddress);
    } catch (e) {
      AppLogger.warning('getHomeAddress failed', e);
      return null;
    }
  }

  static Future<void> setHomeAddress(String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove(AppConstants.keyHomeAddress);
      } else {
        await prefs.setString(AppConstants.keyHomeAddress, value);
      }
    } catch (e) {
      AppLogger.warning('setHomeAddress failed', e);
    }
  }

  /// Liste des rendez-vous (JSON string).
  static Future<String?> getAppointmentsJson() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyAppointments);
    } catch (e) {
      AppLogger.warning('getAppointmentsJson failed', e);
      return null;
    }
  }

  static Future<void> setAppointmentsJson(String? json) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (json == null || json.isEmpty) {
        await prefs.remove(AppConstants.keyAppointments);
      } else {
        await prefs.setString(AppConstants.keyAppointments, json);
      }
    } catch (e) {
      AppLogger.warning('setAppointmentsJson failed', e);
    }
  }

  /// Thème affichage (Premium) : nuit_douce, bleu_aurore, clair.
  static Future<String> getThemeId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(AppConstants.keyThemeId) ?? 'nuit_douce';
    } catch (e) {
      AppLogger.warning('getThemeId failed', e);
      return 'nuit_douce';
    }
  }

  static Future<void> setThemeId(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.keyThemeId, id);
    } catch (e) {
      AppLogger.warning('setThemeId failed', e);
    }
  }

  /// Sons de boutons (clic / glissé). Défaut : false.
  static Future<bool> getSoundFeedbackEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(AppConstants.keySoundFeedbackEnabled) ?? false;
    } catch (e) {
      AppLogger.warning('getSoundFeedbackEnabled failed', e);
      return false;
    }
  }

  static Future<void> setSoundFeedbackEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keySoundFeedbackEnabled, value);
    } catch (e) {
      AppLogger.warning('setSoundFeedbackEnabled failed', e);
    }
  }

  /// Afficher l'horoscope du jour dans la carte du jour. Défaut : false (option discrète).
  static Future<bool> getHoroscopeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(AppConstants.keyHoroscopeEnabled) ?? false;
    } catch (e) {
      AppLogger.warning('getHoroscopeEnabled failed', e);
      return false;
    }
  }

  static Future<void> setHoroscopeEnabled(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keyHoroscopeEnabled, value);
    } catch (e) {
      AppLogger.warning('setHoroscopeEnabled failed', e);
    }
  }
}
