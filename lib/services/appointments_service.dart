import 'dart:convert';
import '../core/app_logger.dart';
import '../models/appointment_model.dart';
import 'settings_service.dart';

/// Stockage et lecture des rendez-vous (délégué à [SettingsService]).
///
/// Les rendez-vous sont sérialisés en JSON et stockés via SharedPreferences.
class AppointmentsService {
  /// Charge la liste des rendez-vous depuis le stockage.
  /// Retourne une liste vide si aucune donnée ou en cas d'erreur (loguée).
  static Future<List<AppointmentModel>> load() async {
    try {
      final json = await SettingsService.getAppointmentsJson();
      if (json == null || json.isEmpty) return [];
      final list = jsonDecode(json) as List<dynamic>;
      return list
          .map((e) => AppointmentModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      AppLogger.warning('AppointmentsService.load failed', e);
      AppLogger.debug('AppointmentsService.load stack', st);
      return [];
    }
  }

  /// Enregistre la liste des rendez-vous.
  /// Les erreurs sont loguées.
  static Future<void> save(List<AppointmentModel> list) async {
    try {
      final json = jsonEncode(list.map((e) => e.toJson()).toList());
      await SettingsService.setAppointmentsJson(json);
      AppLogger.debug('AppointmentsService.save', '${list.length} appointments');
    } catch (e, st) {
      AppLogger.warning('AppointmentsService.save failed', e);
      AppLogger.debug('AppointmentsService.save stack', st);
    }
  }

  /// Retourne le prochain rendez-vous (date/heure >= maintenant), trié par date.
  /// Retourne null si aucun ou en cas d'erreur lors du chargement.
  static Future<AppointmentModel?> getNext() async {
    try {
      final list = await load();
      final now = DateTime.now();
      final future = list.where((a) => a.dateTime.isAfter(now)).toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return future.isEmpty ? null : future.first;
    } catch (e, st) {
      AppLogger.warning('AppointmentsService.getNext failed', e);
      AppLogger.debug('AppointmentsService.getNext stack', st);
      return null;
    }
  }
}
