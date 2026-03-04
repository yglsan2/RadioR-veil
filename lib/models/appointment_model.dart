/// Modèle d'un rendez-vous affiché sur l'accueil (prochain RDV).
///
/// [id] identifiant unique, [title] libellé, [dateTime] date et heure,
/// [note] optionnel.
class AppointmentModel {
  AppointmentModel({
    required this.id,
    required this.title,
    required this.dateTime,
    this.note,
  });

  final String id;
  final String title;
  final DateTime dateTime;
  final String? note;

  /// Sérialisation JSON pour le stockage SharedPreferences.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateTime': dateTime.toIso8601String(),
        'note': note,
      };

  /// Désérialisation depuis le stockage.
  static AppointmentModel fromJson(Map<String, dynamic> json) => AppointmentModel(
        id: json['id'] as String,
        title: json['title'] as String,
        dateTime: DateTime.parse(json['dateTime'] as String),
        note: json['note'] as String?,
      );
}
