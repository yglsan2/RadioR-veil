/// Un événement enregistré (réveil sonné, arrêté, snooze).
class AlarmEvent {
  AlarmEvent({
    required this.alarmId,
    required this.nativeId,
    required this.occurredAt,
    this.snoozeCount = 0,
    this.soundAssetPath,
    this.actualWakeMinutes,
  });

  final String alarmId;
  final int nativeId;
  final DateTime occurredAt;
  final int snoozeCount;
  final String? soundAssetPath;
  /// Minutes après l'heure cible (négatif = avant) quand le réveil a sonné.
  final int? actualWakeMinutes;

  Map<String, dynamic> toJson() => {
        'alarmId': alarmId,
        'nativeId': nativeId,
        'occurredAt': occurredAt.toIso8601String(),
        'snoozeCount': snoozeCount,
        'soundAssetPath': soundAssetPath,
        'actualWakeMinutes': actualWakeMinutes,
      };

  static AlarmEvent fromJson(Map<String, dynamic> json) {
    return AlarmEvent(
      alarmId: json['alarmId'] as String,
      nativeId: (json['nativeId'] as num).toInt(),
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      snoozeCount: (json['snoozeCount'] as num?)?.toInt() ?? 0,
      soundAssetPath: json['soundAssetPath'] as String?,
      actualWakeMinutes: (json['actualWakeMinutes'] as num?)?.toInt(),
    );
  }
}
