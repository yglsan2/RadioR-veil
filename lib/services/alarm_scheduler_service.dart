import 'dart:async';
import 'dart:math';
import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/services.dart';
import '../core/app_errors.dart';
import '../core/app_logger.dart';
import '../core/constants.dart';
import '../models/alarm_model.dart';

/// Calcule l'heure effective du réveil dans la fenêtre Smart Wake.
DateTime computeSmartWakeTime(DateTime target, int windowMinutes) {
  if (windowMinutes <= 0) return target;
  final windowStart = target.subtract(Duration(minutes: windowMinutes));
  final random = Random();
  final minutesInWindow = random.nextInt(windowMinutes);
  return windowStart.add(Duration(minutes: minutesInWindow));
}

/// Retourne la prochaine date/heure cible, ou null si alarme une fois et date passée.
DateTime? nextTargetDateTime(AlarmModel model) {
  final now = DateTime.now();
  if (model.oneTimeDate != null) {
    final target = DateTime(
      model.oneTimeDate!.year,
      model.oneTimeDate!.month,
      model.oneTimeDate!.day,
      model.targetTime.hour,
      model.targetTime.minute,
    );
    if (target.isBefore(now)) return null;
    return target;
  }
  var target = DateTime(
    now.year,
    now.month,
    now.day,
    model.targetTime.hour,
    model.targetTime.minute,
  );
  if (target.isBefore(now)) {
    target = target.add(const Duration(days: 1));
  }
  while (!model.weekdays.contains(target.weekday)) {
    target = target.add(const Duration(days: 1));
  }
  if (model.recurrenceEndDate != null) {
    final endDate = DateTime(model.recurrenceEndDate!.year, model.recurrenceEndDate!.month, model.recurrenceEndDate!.day);
    final targetDate = DateTime(target.year, target.month, target.day);
    if (targetDate.isAfter(endDate)) return null;
  }
  return target;
}

/// Service de programmation des alarmes (plugin [Alarm]).
///
/// Gère l'initialisation, la planification (réveil principal et alarme aube),
/// le snooze, l'annulation, et le calcul de la prochaine heure de sonnerie.
/// Les alarmes aube utilisent un ID dérivé ([nativeId] + [AppConstants.dawnNativeIdOffset]).
class AlarmSchedulerService {
  /// Retourne [path] si valide ; pour un asset, vérifie son existence (sinon null = son système).
  static Future<String?> _resolveAudioPath(String? path) async {
    if (path == null || path.isEmpty) return null;
    if (!path.startsWith('assets/')) return path; // chemin fichier local
    try {
      await rootBundle.load(path);
      return path;
    } catch (_) {
      return null;
    }
  }

  /// Initialise le plugin alarm ; lance [InitError] en cas d'échec.
  static Future<void> init() async {
    try {
      await Alarm.init();
      await Alarm.checkAlarm();
      _initRingStream();
      AppLogger.info('AlarmSchedulerService.init OK');
    } catch (e, st) {
      AppLogger.error('AlarmSchedulerService.init failed', e, st);
      throw InitError(e.toString());
    }
  }

  static Future<bool> scheduleAlarm(AlarmModel model) async {
    if (!model.enabled) {
      AppLogger.debug('scheduleAlarm: disabled, cancel', model.nativeId);
      return cancelAlarm(model.nativeId);
    }
    if (model.nativeId < 1) return false;
    final target = nextTargetDateTime(model);
    if (target == null) {
      AppLogger.debug('scheduleAlarm: one-time expired', model.nativeId);
      return cancelAlarm(model.nativeId);
    }
    try {
      final triggerTime = computeSmartWakeTime(
        target,
        model.smartWakeWindowMinutes,
      );
      final useSilent = model.silentAlarm;
      final fadeSeconds = model.effectiveFadeInSeconds;
      final volumeSettings = VolumeSettings.fade(
        fadeDuration: Duration(seconds: fadeSeconds),
        volume: useSilent ? 0.0 : model.volume,
        volumeEnforced: false,
      );
      final notificationSettings = NotificationSettings(
        title: 'MeloClock',
        body: model.label,
        stopButton: 'Arrêter',
      );
      final useLiveMidi = model.useLiveMidi;
      final rawPath = useSilent ? null : (useLiveMidi ? null : model.soundAssetPath);
      final assetPath = await _resolveAudioPath(rawPath);
      final settings = AlarmSettings(
        id: model.nativeId,
        dateTime: triggerTime,
        assetAudioPath: assetPath,
        volumeSettings: volumeSettings,
        notificationSettings: notificationSettings,
        loopAudio: !useSilent && !useLiveMidi,
        vibrate: model.vibrate || useSilent || useLiveMidi,
      );
      var ok = await Alarm.set(alarmSettings: settings);
      if (ok && model.dawnSimulatorEnabled) {
        final dawnTrigger = target.subtract(Duration(minutes: model.dawnSimulatorStartBeforeMinutes));
        if (dawnTrigger.isAfter(DateTime.now())) {
          final dawnId = model.nativeId + AppConstants.dawnNativeIdOffset;
          final dawnSettings = AlarmSettings(
            id: dawnId,
            dateTime: dawnTrigger,
            assetAudioPath: null,
            volumeSettings: const VolumeSettings.fixed(volume: 0.0),
            notificationSettings: NotificationSettings(
              title: 'MeloClock',
              body: 'Simulateur d\'aube — ${model.label}',
              stopButton: 'Ouvrir',
            ),
            loopAudio: false,
            vibrate: false,
          );
          ok = await Alarm.set(alarmSettings: dawnSettings);
          AppLogger.info('scheduleAlarm', 'dawn id=$dawnId at $dawnTrigger');
        }
      }
      AppLogger.info('scheduleAlarm', 'id=${model.nativeId} at $triggerTime');
      return ok;
    } catch (e, st) {
      AppLogger.error('scheduleAlarm failed', e, st);
      throw AlarmScheduleError(e.toString());
    }
  }

  static Future<bool> scheduleSnooze(AlarmModel model, Duration delay) async {
    if (model.nativeId < 1) return false;
    final triggerTime = DateTime.now().add(delay);
    final useSilent = model.silentAlarm;
    try {
      final volumeSettings = VolumeSettings.fade(
        fadeDuration: Duration(seconds: model.fadeInSeconds),
        volume: useSilent ? 0.0 : model.volume,
        volumeEnforced: false,
      );
      final notificationSettings = NotificationSettings(
        title: 'MeloClock',
        body: model.label,
        stopButton: 'Arrêter',
      );
      final useLiveMidi = model.useLiveMidi;
      final rawPath = useSilent ? null : (useLiveMidi ? null : model.soundAssetPath);
      final assetPath = await _resolveAudioPath(rawPath);
      final settings = AlarmSettings(
        id: model.nativeId,
        dateTime: triggerTime,
        assetAudioPath: assetPath,
        volumeSettings: volumeSettings,
        notificationSettings: notificationSettings,
        loopAudio: !useSilent && !useLiveMidi,
        vibrate: model.vibrate || useSilent || useLiveMidi,
      );
      final ok = await Alarm.set(alarmSettings: settings);
      AppLogger.info('scheduleSnooze', 'id=${model.nativeId} in ${delay.inMinutes}min');
      return ok;
    } catch (e, st) {
      AppLogger.error('scheduleSnooze failed', e, st);
      throw AlarmScheduleError(e.toString());
    }
  }

  static Future<bool> cancelAlarm(int nativeId) async {
    if (nativeId < 1) return true;
    try {
      await Alarm.stop(nativeId);
      final dawnId = nativeId + AppConstants.dawnNativeIdOffset;
      try {
        await Alarm.stop(dawnId);
      } catch (_) {
        // Alarme aube peut ne pas exister.
      }
      return true;
    } catch (e, st) {
      AppLogger.error('cancelAlarm failed', e, st);
      throw AlarmCancelError(e.toString());
    }
  }

  /// Retourne le nativeId « principal » si [firedId] est une alarme aube, sinon null.
  static int? getMainIdIfDawnAlarm(int firedId) {
    if (firedId >= AppConstants.dawnNativeIdOffset) {
      return firedId - AppConstants.dawnNativeIdOffset;
    }
    return null;
  }

  /// Calcule la prochaine heure de sonnerie (pour affichage "dans X h Y min").
  static DateTime? getNextRingTime(AlarmModel model) {
    if (!model.enabled) return null;
    final target = nextTargetDateTime(model);
    if (target == null) return null;
    return computeSmartWakeTime(target, model.smartWakeWindowMinutes);
  }

  static Future<List<AlarmSettings>> getScheduledAlarms() async {
    try {
      return await Alarm.getAlarms();
    } catch (e) {
      AppLogger.warning('getScheduledAlarms failed', e);
      return [];
    }
  }

  static final StreamController<AlarmSettings> _ringStreamController =
      StreamController<AlarmSettings>.broadcast(sync: true);
  static StreamSubscription<AlarmSet>? _ringSubscription;
  static AlarmSet _prevRinging = AlarmSet.empty();

  /// Stream des alarmes qui se mettent à sonner (API non dépréciée [Alarm.ringing]).
  static Stream<AlarmSettings> get ringStream => _ringStreamController.stream;

  static void _initRingStream() {
    if (_ringSubscription != null) return;
    try {
      _ringSubscription = Alarm.ringing.listen((AlarmSet newSet) {
        try {
          for (final alarm in newSet.alarms) {
            if (!_prevRinging.contains(alarm)) {
              _ringStreamController.add(alarm);
            }
          }
          _prevRinging = newSet;
        } catch (e, st) {
          AppLogger.error('Alarm.ringing listener', e, st);
        }
      });
      AppLogger.debug('AlarmSchedulerService', 'ring stream listening');
    } catch (e, st) {
      AppLogger.error('AlarmSchedulerService._initRingStream', e, st);
    }
  }
}
