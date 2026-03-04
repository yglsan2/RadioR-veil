import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm_event.dart';
import '../../core/app_logger.dart';

/// Statistiques et historique des réveils (Premium).
///
/// Enregistre les arrêts de réveil ([recordAlarmStopped]), fournit
/// les événements récents et des agrégats (snooze moyen, suggestion de son).
class StatsService {
  static const String _keyEvents = 'smart_wake_events';
  static const int _maxEvents = 500;

  /// Enregistre un arrêt de réveil (avec snooze count et son utilisé).
  static Future<void> recordAlarmStopped(AlarmEvent event) async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyEvents);
      final list = raw != null
          ? (jsonDecode(raw) as List<dynamic>)
              .map((e) => AlarmEvent.fromJson(e as Map<String, dynamic>))
              .toList()
          : <AlarmEvent>[];
      list.insert(0, event);
      while (list.length > _maxEvents) {
        list.removeLast();
      }
      await prefs.setString(
          _keyEvents, jsonEncode(list.map((e) => e.toJson()).toList()));
      AppLogger.debug('StatsService.recordAlarmStopped', event.alarmId);
    } catch (e, st) {
      AppLogger.error('StatsService.recordAlarmStopped failed', e, st);
    }
  }

  /// Retourne les [limit] derniers événements (réveils arrêtés).
  static Future<List<AlarmEvent>> getRecentEvents({int limit = 100}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyEvents);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .take(limit)
          .map((e) => AlarmEvent.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      AppLogger.warning('StatsService.getRecentEvents failed', e);
      return [];
    }
  }

  /// Moyenne du nombre de snoozes par réveil (sur les événements récents).
  static Future<double?> averageSnoozeCount() async {
    try {
      final events = await getRecentEvents();
      if (events.isEmpty) return null;
      final sum = events.fold<int>(0, (s, e) => s + e.snoozeCount);
      return sum / events.length;
    } catch (e) {
      AppLogger.warning('StatsService.averageSnoozeCount failed', e);
      return null;
    }
  }

  /// Moyenne de snooze par type de son (asset path ou 'system').
  static Future<Map<String, double>> snoozeBySound() async {
    try {
      final events = await getRecentEvents();
      final map = <String, List<int>>{};
      for (final e in events) {
        final key = e.soundAssetPath ?? 'system';
        map.putIfAbsent(key, () => []).add(e.snoozeCount);
      }
      return map.map((k, v) => MapEntry(k, v.reduce((a, b) => a + b) / v.length));
    } catch (e) {
      AppLogger.warning('StatsService.snoozeBySound failed', e);
      return {};
    }
  }

  /// Suggestion : chemin du son avec le moins de snooze en moyenne (ou null).
  static Future<String?> suggestBetterSound() async {
    try {
      final bySound = await snoozeBySound();
      if (bySound.length < 2) return null;
      final sorted = bySound.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      final best = sorted.first;
      return best.key == 'system' ? null : best.key;
    } catch (e) {
      AppLogger.warning('StatsService.suggestBetterSound failed', e);
      return null;
    }
  }

  /// Liste de suggestions personnalisées (corrélations snooze/son, tendances).
  /// Ex. : « Avec le piano tu snoozes 40 % moins », « Snooze moyen : 1,2 fois ».
  static Future<List<String>> getSuggestions() async {
    final suggestions = <String>[];
    try {
      final events = await getRecentEvents(limit: 200);
      if (events.isEmpty) return suggestions;

      final avgSnooze = await averageSnoozeCount();
      if (avgSnooze != null && events.length >= 5) {
        suggestions.add(
          'Snooze moyen : ${avgSnooze.toStringAsFixed(1)} fois par réveil.',
        );
      }

      final bySound = await snoozeBySound();
      if (bySound.length >= 2) {
        final sorted = bySound.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));
        final best = sorted.first;
        final worst = sorted.last;
        if (best.key != 'system' && worst.key != best.key && worst.value > best.value) {
          final diff = ((worst.value - best.value) / (worst.value + 0.01) * 100).round();
          suggestions.add(
            'Avec « ${_soundLabel(best.key)} » tu snoozes environ $diff % moins qu\'avec d\'autres sons.',
          );
        }
      }

      final byWeekday = <int, List<int>>{};
      for (final e in events) {
        final w = e.occurredAt.weekday;
        byWeekday.putIfAbsent(w, () => []).add(e.snoozeCount);
      }
      if (byWeekday.length >= 3) {
        final weekdayAvg = byWeekday.map((k, v) =>
            MapEntry(k, v.reduce((a, b) => a + b) / v.length));
        final sortedDays = weekdayAvg.entries.toList()
          ..sort((a, b) => a.value.compareTo(b.value));
        final calmDay = sortedDays.first;
        final busyDay = sortedDays.last;
        if (calmDay.key != busyDay.key && calmDay.value < busyDay.value - 0.3) {
          final dayNames = ['', 'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
          suggestions.add(
            'Tu snoozes moins le ${dayNames[calmDay.key]} en moyenne.',
          );
        }
      }
    } catch (e) {
      AppLogger.warning('StatsService.getSuggestions failed', e);
    }
    return suggestions;
  }

  static String _soundLabel(String path) {
    if (path == 'system' || path.isEmpty) return 'son par défaut';
    final name = path.split('/').last;
    if (name.endsWith('.mp3')) return name.replaceAll('.mp3', '');
    return name;
  }
}
