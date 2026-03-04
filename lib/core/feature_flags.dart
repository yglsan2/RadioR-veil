import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';
import 'app_logger.dart';
import 'platform_check_stub.dart' if (dart.library.io) 'platform_check_io.dart' as platform;

/// Drapeaux de fonctionnalités (ex. Premium).
///
/// [isPremium] indique si les options Premium sont actives.
/// Sur Linux, Premium est toujours débloqué pour les tests.
class FeatureFlags {
  /// Retourne true si le mode Premium est activé (ou sur Linux pour tests).
  static Future<bool> get isPremium async {
    try {
      if (platform.isLinuxPlatform) return true;
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(AppConstants.keyPremiumEnabled) ?? false;
      return value;
    } catch (e) {
      AppLogger.warning('FeatureFlags.isPremium failed', e);
      return false;
    }
  }

  /// Active ou désactive le mode Premium.
  static Future<void> setPremium(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keyPremiumEnabled, value);
      AppLogger.debug('FeatureFlags.setPremium', value);
    } catch (e, st) {
      AppLogger.error('FeatureFlags.setPremium failed', e, st);
    }
  }
}
