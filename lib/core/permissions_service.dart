import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';
import 'app_logger.dart';

/// Gestion des permissions Android : notifications (13+) et réveil exact (12+).
///
/// [ensureAlarmPermissions] demande les droits nécessaires au premier lancement
/// ou lorsque [forceAsk] est true. [openSystemSettings] ouvre les paramètres app.
class PermissionsService {
  /// Vérifie et demande si besoin les permissions (notifications + réveil exact).
  ///
  /// Retourne true si les permissions critiques sont accordées.
  /// Sur iOS ou non-Android, retourne true sans rien faire.
  static Future<bool> ensureAlarmPermissions({bool forceAsk = false}) async {
    if (!Platform.isAndroid) {
      AppLogger.debug('ensureAlarmPermissions: not Android, skip');
      return true;
    }
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final alreadyAsked = prefs.getBool(AppConstants.keyPermissionsAsked) ?? false;
      if (alreadyAsked && !forceAsk) {
        final ok = await _checkCritical();
        AppLogger.debug('ensureAlarmPermissions: already asked', ok);
        return ok;
      }
      var notification = await Permission.notification.status;
      if (!notification.isGranted) {
        notification = await Permission.notification.request();
        await prefs.setBool(AppConstants.keyPermissionsAsked, true);
        if (!notification.isGranted) {
          AppLogger.warning('ensureAlarmPermissions: notification denied');
          return false;
        }
      }
      var exactAlarm = await Permission.scheduleExactAlarm.status;
      if (!exactAlarm.isGranted) {
        exactAlarm = await Permission.scheduleExactAlarm.request();
        await prefs.setBool(AppConstants.keyPermissionsAsked, true);
      }
      final ok = await _checkCritical();
      AppLogger.info('ensureAlarmPermissions', ok);
      return ok;
    } catch (e, st) {
      AppLogger.error('ensureAlarmPermissions failed', e, st);
      return false;
    }
  }

  static Future<bool> _checkCritical() async {
    try {
      final notif = await Permission.notification.status;
      return notif.isGranted;
    } catch (e) {
      AppLogger.warning('_checkCritical failed', e);
      return false;
    }
  }

  /// Indique si l'app peut programmer des réveils exacts (Android 12+).
  static Future<bool> canScheduleExactAlarm() async {
    if (!Platform.isAndroid) return true;
    try {
      return await Permission.scheduleExactAlarm.isGranted;
    } catch (e) {
      AppLogger.warning('canScheduleExactAlarm failed', e);
      return false;
    }
  }

  /// Ouvre les paramètres système de l'application.
  static Future<void> openSystemSettings() async {
    try {
      await openAppSettings();
    } catch (e, st) {
      AppLogger.error('openSystemSettings failed', e, st);
    }
  }
}
