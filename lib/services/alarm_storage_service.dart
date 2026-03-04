import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/app_errors.dart';
import '../core/app_logger.dart';
import '../models/alarm_model.dart';

/// Service de persistance des réveils (SharedPreferences).
///
/// Gère le chargement, la sauvegarde et l'attribution des [nativeId]
/// pour le plugin alarm. Gère aussi la migration des réveils sans nativeId.
class AlarmStorageService {
  /// Retourne le prochain ID natif et l'incrémente de façon atomique.
  ///
  /// Utilisé à la création d'un réveil et pour la migration d'anciens modèles.
  static Future<int> getNextNativeId() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      int next = (prefs.getInt(AppConstants.keyNextNativeId) ?? 0);
      if (next < AppConstants.nativeIdMin) next = AppConstants.nativeIdMin;
      final current = next;
      next++;
      if (next > AppConstants.nativeIdMax) next = AppConstants.nativeIdMin;
      await prefs.setInt(AppConstants.keyNextNativeId, next);
      AppLogger.debug('getNextNativeId', current);
      return current;
    } catch (e, st) {
      AppLogger.error('getNextNativeId failed', e, st);
      rethrow;
    }
  }

  /// Charge la liste des réveils depuis le stockage.
  ///
  /// Retourne une liste vide si aucune donnée ou en cas d'erreur de parsing
  /// partiel (entrées corrompues ignorées). Lance [StorageError] en cas
  /// d'échec critique.
  static Future<List<AlarmModel>> loadAlarms() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.keyAlarms);
      if (raw == null || raw.isEmpty) {
        AppLogger.info('loadAlarms: empty storage');
        return [];
      }
      final list = jsonDecode(raw) as List<dynamic>;
      final alarms = <AlarmModel>[];
      for (final e in list) {
        try {
          alarms.add(AlarmModel.fromJson(e as Map<String, dynamic>));
        } catch (e) {
          AppLogger.warning('loadAlarms: skip corrupted entry', e);
          continue;
        }
      }
      bool changed = false;
      for (var i = 0; i < alarms.length; i++) {
        if (alarms[i].nativeId == 0) {
          final nextId = await getNextNativeId();
          alarms[i] = alarms[i].copyWith(nativeId: nextId);
          changed = true;
        }
      }
      if (changed) await _saveRaw(prefs, alarms);
      AppLogger.info('loadAlarms', '${alarms.length} alarms');
      return alarms;
    } catch (e, st) {
      AppLogger.error('loadAlarms failed', e, st);
      throw StorageError(e.toString());
    }
  }

  /// Enregistre la liste des réveils.
  static Future<void> saveAlarms(List<AlarmModel> alarms) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      await _saveRaw(prefs, alarms);
      AppLogger.debug('saveAlarms', '${alarms.length} alarms');
    } catch (e, st) {
      AppLogger.error('saveAlarms failed', e, st);
      throw StorageError(e.toString());
    }
  }

  static Future<void> _saveRaw(SharedPreferences prefs, List<AlarmModel> alarms) async {
    final list = alarms.map((e) => e.toJson()).toList();
    await prefs.setString(AppConstants.keyAlarms, jsonEncode(list));
  }
}
