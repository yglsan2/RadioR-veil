import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import '../models/alarm_model.dart';
import '../models/alarm_group.dart';
import '../core/app_logger.dart';
import '../core/constants.dart';
import '../core/feature_flags.dart';
import '../services/alarm_scheduler_service.dart';
import '../services/alarm_storage_service.dart';
import '../services/alarm_group_storage_service.dart';

/// Provider principal des réveils et des groupes d'alarmes.
///
/// Expose [alarms], [groups], [loaded], [lastError]. Gère le chargement depuis
/// le stockage, la programmation des alarmes (plugin alarm), le snooze,
/// la reprogrammation après sonnerie (alarme une fois désactivée), et les
/// groupes. Toute erreur critique est loguée et stockée dans [lastError] ;
/// [notifyListeners] est appelé après chaque opération (y compris dans [finally]).
class AlarmProvider extends ChangeNotifier {
  List<AlarmModel> _alarms = [];
  List<AlarmGroup> _groups = [];
  bool _loaded = false;
  String? _lastError;
  final Map<int, int> _snoozeCountByNativeId = {};

  List<AlarmModel> get alarms => List.unmodifiable(_alarms);
  List<AlarmGroup> get groups => List.unmodifiable(_groups);
  bool get loaded => _loaded;
  String? get lastError => _lastError;

  /// Nombre de fois que l'utilisateur a appuyé sur Snooze pour ce réveil (session en cours).
  int getSnoozeCount(int nativeId) => _snoozeCountByNativeId[nativeId] ?? 0;

  void incrementSnoozeCount(int nativeId) {
    _snoozeCountByNativeId[nativeId] = (getSnoozeCount(nativeId) + 1);
    notifyListeners();
  }

  void clearSnoozeCount(int nativeId) {
    _snoozeCountByNativeId.remove(nativeId);
    notifyListeners();
  }

  void clearError() {
    _lastError = null;
    notifyListeners();
  }

  /// Charge les réveils depuis le stockage et reprogramme ceux qui sont actifs.
  Future<void> load() async {
    if (_loaded) return;
    _lastError = null;
    try {
      _alarms = await AlarmStorageService.loadAlarms();
      _groups = await AlarmGroupStorageService.loadGroups();
      for (final alarm in _alarms) {
        if (alarm.enabled && alarm.nativeId >= 1) {
          try {
            await AlarmSchedulerService.scheduleAlarm(alarm);
          } catch (e) {
            AppLogger.warning('load: schedule failed for ${alarm.nativeId}', e);
          }
        }
      }
      _loaded = true;
      AppLogger.info('AlarmProvider.load', '${_alarms.length} alarms');
    } catch (e, st) {
      AppLogger.error('AlarmProvider.load failed', e, st);
      _lastError = e is Exception ? e.toString() : e.toString();
      _loaded = true;
    } finally {
      notifyListeners();
    }
  }

  /// Retourne le réveil dont l'ID natif est [nativeId], ou null.
  AlarmModel? getAlarmByNativeId(int nativeId) {
    try {
      return _alarms.firstWhere((a) => a.nativeId == nativeId);
    } catch (_) {
      return null;
    }
  }

  /// Reprogramme la prochaine occurrence après arrêt du réveil (ou désactive si alarme une fois).
  Future<void> rescheduleAfterRing(int nativeId) async {
    final alarm = getAlarmByNativeId(nativeId);
    if (alarm == null) return;
    try {
      if (alarm.isOneTime) {
        await AlarmSchedulerService.cancelAlarm(alarm.nativeId);
        final i = _alarms.indexWhere((a) => a.id == alarm.id);
        if (i >= 0) {
          _alarms[i] = alarm.copyWith(enabled: false);
          await AlarmStorageService.saveAlarms(_alarms);
        }
        AppLogger.debug('rescheduleAfterRing: one-time disabled', nativeId);
      } else if (alarm.enabled) {
        await AlarmSchedulerService.scheduleAlarm(alarm);
        AppLogger.debug('rescheduleAfterRing', nativeId);
      }
    } catch (e) {
      AppLogger.warning('rescheduleAfterRing failed', e);
    } finally {
      notifyListeners();
    }
  }

  /// Prochaine heure de sonnerie pour [alarm] (pour affichage "dans X h Y min").
  DateTime? getNextRingTime(AlarmModel alarm) =>
      AlarmSchedulerService.getNextRingTime(alarm);

  /// Ajoute un nouveau réveil (attribution de nativeId si 0).
  /// En version gratuite, limite à [AppConstants.maxAlarmsFree] réveils.
  Future<void> addAlarm(AlarmModel alarm) async {
    _lastError = null;
    var model = alarm;
    if (model.nativeId == 0) {
      final premium = await FeatureFlags.isPremium;
      if (!premium && _alarms.length >= AppConstants.maxAlarmsFree) {
        _lastError = 'Passez à MeloClock Premium pour ajouter plus de ${AppConstants.maxAlarmsFree} réveils.';
        notifyListeners();
        throw Exception(_lastError);
      }
    }
    try {
      if (model.nativeId == 0) {
        final nextId = await AlarmStorageService.getNextNativeId();
        model = model.copyWith(nativeId: nextId);
      }
      _alarms.add(model);
      await AlarmStorageService.saveAlarms(_alarms);
      if (model.enabled) {
        try {
          await AlarmSchedulerService.scheduleAlarm(model);
        } catch (e, st) {
          AppLogger.warning('addAlarm: schedule failed (alarme enregistrée)', e);
          AppLogger.debug('addAlarm schedule stack', st);
        }
      }
      AppLogger.info('addAlarm', model.id);
    } catch (e, st) {
      _alarms.remove(model);
      AppLogger.error('addAlarm failed', e, st);
      _lastError = e is Exception ? e.toString() : e.toString();
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Met à jour un réveil existant (annulation puis reprogrammation si actif).
  Future<void> updateAlarm(AlarmModel alarm) async {
    _lastError = null;
    final i = _alarms.indexWhere((a) => a.id == alarm.id);
    if (i < 0) return;
    final previous = _alarms[i];
    try {
      try {
        await AlarmSchedulerService.cancelAlarm(previous.nativeId);
      } catch (_) {}
      _alarms[i] = alarm;
      await AlarmStorageService.saveAlarms(_alarms);
      if (alarm.enabled) {
        try {
          await AlarmSchedulerService.scheduleAlarm(alarm);
        } catch (e, st) {
          AppLogger.warning('updateAlarm: schedule failed (réveil mis à jour)', e);
          AppLogger.debug('updateAlarm schedule stack', st);
        }
      }
      AppLogger.info('updateAlarm', alarm.id);
    } catch (e, st) {
      _alarms[i] = previous;
      AppLogger.error('updateAlarm failed', e, st);
      _lastError = e is Exception ? e.toString() : e.toString();
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Supprime le réveil [id] (annulation native + persistance).
  Future<void> removeAlarm(String id) async {
    _lastError = null;
    final i = _alarms.indexWhere((a) => a.id == id);
    if (i < 0) return;
    final nativeId = _alarms[i].nativeId;
    try {
      await AlarmSchedulerService.cancelAlarm(nativeId);
      _alarms.removeAt(i);
      await AlarmStorageService.saveAlarms(_alarms);
      AppLogger.info('removeAlarm', id);
    } catch (e, st) {
      AppLogger.error('removeAlarm failed', e, st);
      _lastError = e is Exception ? e.toString() : e.toString();
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Active ou désactive le réveil [id].
  Future<void> setEnabled(String id, bool enabled) async {
    _lastError = null;
    final i = _alarms.indexWhere((a) => a.id == id);
    if (i < 0) return;
    final updated = _alarms[i].copyWith(enabled: enabled);
    try {
      await AlarmSchedulerService.cancelAlarm(_alarms[i].nativeId);
      _alarms[i] = updated;
      await AlarmStorageService.saveAlarms(_alarms);
      if (enabled) {
        await AlarmSchedulerService.scheduleAlarm(updated);
      }
      AppLogger.debug('setEnabled', '$id -> $enabled');
    } catch (e, st) {
      AppLogger.error('setEnabled failed', e, st);
      _lastError = e is Exception ? e.toString() : e.toString();
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Ajoute un groupe et sauvegarde.
  Future<void> addGroup(AlarmGroup group) async {
    try {
      _groups.add(group);
      await AlarmGroupStorageService.saveGroups(_groups);
      AppLogger.info('addGroup', group.name);
    } catch (e, st) {
      _groups.remove(group);
      AppLogger.error('addGroup failed', e, st);
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Supprime un groupe et enlève la référence sur les alarmes.
  Future<void> removeGroup(String groupId) async {
    try {
      _groups.removeWhere((g) => g.id == groupId);
      for (var i = 0; i < _alarms.length; i++) {
        if (_alarms[i].groupId == groupId) {
          _alarms[i] = _alarms[i].copyWith(groupId: null);
        }
      }
      await AlarmStorageService.saveAlarms(_alarms);
      await AlarmGroupStorageService.saveGroups(_groups);
      AppLogger.info('removeGroup', groupId);
    } catch (e, st) {
      AppLogger.error('removeGroup failed', e, st);
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Stream<AlarmSettings> get ringStream => AlarmSchedulerService.ringStream;
}
