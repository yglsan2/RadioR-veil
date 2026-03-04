import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_logger.dart';
import '../core/constants.dart';
import '../models/alarm_group.dart';

/// Persistance des groupes d'alarmes (SharedPreferences).
///
/// Charge et enregistre la liste des [AlarmGroup] utilisée pour organiser les réveils.
class AlarmGroupStorageService {
  /// Charge la liste des groupes depuis le stockage.
  /// Retourne une liste vide si aucune donnée ou en cas d'erreur (loguée).
  static Future<List<AlarmGroup>> loadGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.keyAlarmGroups);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      final groups = list
          .map((e) => AlarmGroup.fromJson(e as Map<String, dynamic>))
          .toList();
      AppLogger.debug('loadGroups', '${groups.length} groups');
      return groups;
    } catch (e, st) {
      AppLogger.warning('AlarmGroupStorageService.loadGroups failed', e);
      AppLogger.debug('loadGroups stack', st);
      return [];
    }
  }

  /// Enregistre la liste des groupes.
  /// Les erreurs sont loguées ; aucune exception n'est propagée.
  static Future<void> saveGroups(List<AlarmGroup> groups) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.keyAlarmGroups,
        jsonEncode(groups.map((e) => e.toJson()).toList()),
      );
      AppLogger.debug('saveGroups', '${groups.length} groups');
    } catch (e, st) {
      AppLogger.warning('AlarmGroupStorageService.saveGroups failed', e);
      AppLogger.debug('saveGroups stack', st);
    }
  }
}
