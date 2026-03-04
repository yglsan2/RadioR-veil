import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../core/app_logger.dart';

/// Service publicité (AdMob). Utilisé uniquement en version gratuite sur Android.
///
/// Initialiser avec [AdService.init] au démarrage de l'app.
/// Sur Linux / iOS sans plugin, l'init est ignorée sans erreur.
class AdService {
  static bool _initialized = false;

  /// ID app AdMob (test). En prod : remplacer par votre ca-app-pub-xxx.
  static const String androidAppId = 'ca-app-pub-3940256099942544~3347511713';

  /// ID bannière (test). En prod : votre ID bannière.
  static const String androidBannerUnitId = 'ca-app-pub-3940256099942544/6300978111';

  /// Initialise le SDK AdMob. À appeler une fois au démarrage. No-op si plugin absent (ex. Linux).
  static Future<void> init() async {
    if (_initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      AppLogger.debug('AdService.init', 'OK');
    } catch (e, st) {
      final msg = e.toString();
      if (msg.contains('MissingPlugin') ||
          msg.contains('No implementation found') ||
          e.runtimeType.toString().contains('MissingPlugin')) {
        AppLogger.debug('AdService.init', 'Plugin absent (Linux/desktop), ignoré');
        return;
      }
      AppLogger.warning('AdService.init failed', e);
      AppLogger.debug('AdService.init stack', st);
    }
  }
}
