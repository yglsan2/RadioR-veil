/// Groupe d'alarmes pour les organiser (ex. "Travail", "Week-end").
///
/// [id] identifiant unique, [name] libellé affiché dans l'édition du réveil.
class AlarmGroup {
  AlarmGroup({required this.id, required this.name});
  final String id;
  final String name;

  /// Sérialisation JSON pour [AlarmGroupStorageService].
  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  /// Désérialisation depuis le stockage.
  static AlarmGroup fromJson(Map<String, dynamic> json) => AlarmGroup(
        id: json['id'] as String,
        name: json['name'] as String,
      );
}
