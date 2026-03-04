import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:just_audio_media_kit/just_audio_media_kit.dart';
import 'package:provider/provider.dart';
import 'core/app_logger.dart';
import 'core/app_theme.dart';
import 'core/error_handling.dart';
import 'core/theme_notifier.dart';
import 'premium/services/ad_service.dart';
import 'providers/alarm_provider.dart';
import 'screens/home_screen.dart';
import 'services/alarm_scheduler_service.dart';

/// Point d'entrée MeloClock.
///
/// Initialise le scheduler alarm (réveils natifs), verrouille le portrait,
/// puis lance l'app.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupGlobalErrorHandling();
  await initializeDateFormatting('fr_FR', null);
  // Backend audio Linux/Windows (just_audio utilise media_kit ; Android/iOS ont leur backend natif).
  try {
    JustAudioMediaKit.ensureInitialized();
  } catch (e, st) {
    AppLogger.warning('main: JustAudioMediaKit.ensureInitialized failed (OK sur Android/iOS)', e);
    AppLogger.debug('main: stackTrace', st);
  }
  await AdService.init();
  try {
    await AlarmSchedulerService.init();
  } catch (e, st) {
    AppLogger.warning('main: AlarmSchedulerService.init failed, app continues', e);
    AppLogger.debug('main: stackTrace', st);
  } finally {
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    } catch (e) {
      AppLogger.warning('main: setPreferredOrientations failed', e);
    }
  }
  runApp(const SmartWakeApp());
}

/// Application MeloClock.
class SmartWakeApp extends StatelessWidget {
  const SmartWakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AlarmProvider()),
        ChangeNotifierProvider(create: (_) => ThemeNotifier()),
      ],
      child: Consumer<ThemeNotifier>(
        builder: (context, themeNotifier, _) => MaterialApp(
          title: 'MeloClock',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.fromId(themeNotifier.themeId),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
