import '../core/constants.dart';

/// Profil de montée progressive du son (doux, normal, rapide, personnalisé).
enum ProgressiveSoundPreset {
  gentle,
  normal,
  quick,
  custom,
}

/// Type de défi pour éteindre l'alarme (réveil garanti).
enum AlarmChallengeType {
  none,
  math,
  shake,
  walk,
  barcode,
}

/// Modèle d'un réveil pour MeloClock.
///
/// [soundAssetPath] : chemin asset ou fichier importé.
/// [oneTimeDate] : si non null, l'alarme ne sonne qu'une fois à cette date.
/// [silentAlarm] : true = vibration seule, pas de son.
/// [challengeType] : défi à réussir pour éteindre (maths, secousses, marcher, code-barres).
class AlarmModel {
  AlarmModel({
    required this.id,
    required this.nativeId,
    required this.label,
    required this.targetTime,
    this.smartWakeWindowMinutes = 30,
    this.soundAssetPath,
    this.enabled = true,
    this.snoozeMinutes = 5,
    this.snoozeEnabled = true,
    this.maxSnoozeCount,
    this.volume = 0.8,
    this.fadeInSeconds = 30,
    this.vibrate = true,
    this.vibrationIntensity = 1.0,
    this.vibrationPattern,
    this.silentAlarm = false,
    this.weekdays = const [1, 2, 3, 4, 5],
    this.oneTimeDate,
    this.recurrenceEndDate,
    this.groupId,
    this.challengeType = AlarmChallengeType.none,
    this.challengeShakeCount = 5,
    this.challengeWalkSteps = 10,
    this.challengeBarcodeValue,
    this.dawnSimulatorEnabled = false,
    this.dawnSimulatorDurationMinutes = 20,
    this.dawnSimulatorStartBeforeMinutes = 25,
    this.progressiveSoundPreset = ProgressiveSoundPreset.normal,
    this.startVolume = 0.0,
    this.useLiveMidi = false,
  })  : assert(smartWakeWindowMinutes >= AppConstants.smartWakeWindowMin &&
            smartWakeWindowMinutes <= AppConstants.smartWakeWindowMax),
        assert(fadeInSeconds >= AppConstants.fadeInSecondsMin &&
            fadeInSeconds <= AppConstants.fadeInSecondsMax),
        assert(weekdays.isNotEmpty),
        assert(nativeId >= 0 && nativeId <= AppConstants.nativeIdMax);

  final String id;
  final int nativeId;
  final String label;
  final DateTime targetTime;
  final int smartWakeWindowMinutes;
  final String? soundAssetPath;
  final bool enabled;
  final int snoozeMinutes;
  final bool snoozeEnabled;
  /// Nombre max de snooze (null = illimité).
  final int? maxSnoozeCount;
  final double volume;
  final int fadeInSeconds;
  final bool vibrate;
  /// Intensité vibration 0.0–1.0 (pour usage futur natif).
  final double vibrationIntensity;
  /// Motif en ms [pause, vibre, pause, vibre...] (pour usage futur natif).
  final List<int>? vibrationPattern;
  /// Alarme silencieuse : vibration seule, pas de son.
  final bool silentAlarm;
  final List<int> weekdays;
  /// Si non null : alarme une seule fois à cette date (jour seulement).
  final DateTime? oneTimeDate;
  /// Si non null (répétition) : ne plus sonner après cette date (jour seulement).
  final DateTime? recurrenceEndDate;
  /// Groupe d'alarmes (optionnel).
  final String? groupId;
  /// Défi pour éteindre l'alarme : maths, secousses, marcher, scanner un code.
  final AlarmChallengeType challengeType;
  /// Nombre de secousses requises (si [challengeType] == shake).
  final int challengeShakeCount;
  /// Nombre de pas détectés (si [challengeType] == walk).
  final int challengeWalkSteps;
  /// Valeur du code-barres à scanner (si [challengeType] == barcode).
  final String? challengeBarcodeValue;
  /// Simulateur d'aube : lumière progressive avant le réveil.
  final bool dawnSimulatorEnabled;
  /// Durée du simulateur d'aube en minutes.
  final int dawnSimulatorDurationMinutes;
  /// Démarrage du simulateur X minutes avant l'heure du réveil.
  final int dawnSimulatorStartBeforeMinutes;
  /// Profil de montée du son (doux / normal / rapide / personnalisé).
  final ProgressiveSoundPreset progressiveSoundPreset;
  /// Volume de départ (0.0 à 0.3) pour la montée progressive.
  final double startVolume;
  /// Réveil musical MIDI en temps réel (Premium). Si true, la sonnerie est générée en direct.
  final bool useLiveMidi;

  /// Durée effective du fade en secondes (selon preset ou personnalisé).
  int get effectiveFadeInSeconds {
    switch (progressiveSoundPreset) {
      case ProgressiveSoundPreset.gentle: return 60;
      case ProgressiveSoundPreset.normal: return 30;
      case ProgressiveSoundPreset.quick: return 10;
      case ProgressiveSoundPreset.custom: return fadeInSeconds;
    }
  }

  /// Alarme à une date précise (une fois) plutôt que récurrente.
  bool get isOneTime => oneTimeDate != null;

  /// True si un défi doit être réussi pour éteindre l'alarme.
  bool get hasChallenge => challengeType != AlarmChallengeType.none;

  AlarmModel copyWith({
    String? id,
    int? nativeId,
    String? label,
    DateTime? targetTime,
    int? smartWakeWindowMinutes,
    String? soundAssetPath,
    bool? enabled,
    int? snoozeMinutes,
    bool? snoozeEnabled,
    int? maxSnoozeCount,
    double? volume,
    int? fadeInSeconds,
    bool? vibrate,
    double? vibrationIntensity,
    List<int>? vibrationPattern,
    bool? silentAlarm,
    List<int>? weekdays,
    DateTime? oneTimeDate,
    DateTime? recurrenceEndDate,
    String? groupId,
    AlarmChallengeType? challengeType,
    int? challengeShakeCount,
    int? challengeWalkSteps,
    String? challengeBarcodeValue,
    bool? dawnSimulatorEnabled,
    int? dawnSimulatorDurationMinutes,
    int? dawnSimulatorStartBeforeMinutes,
    ProgressiveSoundPreset? progressiveSoundPreset,
    double? startVolume,
    bool? useLiveMidi,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      nativeId: nativeId ?? this.nativeId,
      label: label ?? this.label,
      targetTime: targetTime ?? this.targetTime,
      smartWakeWindowMinutes:
          smartWakeWindowMinutes ?? this.smartWakeWindowMinutes,
      soundAssetPath: soundAssetPath ?? this.soundAssetPath,
      enabled: enabled ?? this.enabled,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      snoozeEnabled: snoozeEnabled ?? this.snoozeEnabled,
      maxSnoozeCount: maxSnoozeCount ?? this.maxSnoozeCount,
      volume: volume ?? this.volume,
      fadeInSeconds: fadeInSeconds ?? this.fadeInSeconds,
      vibrate: vibrate ?? this.vibrate,
      vibrationIntensity: vibrationIntensity ?? this.vibrationIntensity,
      vibrationPattern: vibrationPattern ?? this.vibrationPattern,
      silentAlarm: silentAlarm ?? this.silentAlarm,
      weekdays: weekdays ?? this.weekdays,
      oneTimeDate: oneTimeDate ?? this.oneTimeDate,
      recurrenceEndDate: recurrenceEndDate ?? this.recurrenceEndDate,
      groupId: groupId ?? this.groupId,
      challengeType: challengeType ?? this.challengeType,
      challengeShakeCount: challengeShakeCount ?? this.challengeShakeCount,
      challengeWalkSteps: challengeWalkSteps ?? this.challengeWalkSteps,
      challengeBarcodeValue: challengeBarcodeValue ?? this.challengeBarcodeValue,
      dawnSimulatorEnabled: dawnSimulatorEnabled ?? this.dawnSimulatorEnabled,
      dawnSimulatorDurationMinutes: dawnSimulatorDurationMinutes ?? this.dawnSimulatorDurationMinutes,
      dawnSimulatorStartBeforeMinutes: dawnSimulatorStartBeforeMinutes ?? this.dawnSimulatorStartBeforeMinutes,
      progressiveSoundPreset: progressiveSoundPreset ?? this.progressiveSoundPreset,
      startVolume: startVolume ?? this.startVolume,
      useLiveMidi: useLiveMidi ?? this.useLiveMidi,
    );
  }

  static String _progressivePresetToJson(ProgressiveSoundPreset p) {
    switch (p) {
      case ProgressiveSoundPreset.gentle: return 'gentle';
      case ProgressiveSoundPreset.normal: return 'normal';
      case ProgressiveSoundPreset.quick: return 'quick';
      case ProgressiveSoundPreset.custom: return 'custom';
    }
  }

  static ProgressiveSoundPreset _progressivePresetFromJson(String? s) {
    switch (s) {
      case 'gentle': return ProgressiveSoundPreset.gentle;
      case 'quick': return ProgressiveSoundPreset.quick;
      case 'custom': return ProgressiveSoundPreset.custom;
      default: return ProgressiveSoundPreset.normal;
    }
  }

  static String _challengeTypeToJson(AlarmChallengeType t) {
    switch (t) {
      case AlarmChallengeType.none: return 'none';
      case AlarmChallengeType.math: return 'math';
      case AlarmChallengeType.shake: return 'shake';
      case AlarmChallengeType.walk: return 'walk';
      case AlarmChallengeType.barcode: return 'barcode';
    }
  }

  static AlarmChallengeType _challengeTypeFromJson(String? s) {
    switch (s) {
      case 'math': return AlarmChallengeType.math;
      case 'shake': return AlarmChallengeType.shake;
      case 'walk': return AlarmChallengeType.walk;
      case 'barcode': return AlarmChallengeType.barcode;
      default: return AlarmChallengeType.none;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nativeId': nativeId,
        'label': label,
        'targetTime': targetTime.toIso8601String(),
        'smartWakeWindowMinutes': smartWakeWindowMinutes,
        'soundAssetPath': soundAssetPath,
        'enabled': enabled,
        'snoozeMinutes': snoozeMinutes,
        'snoozeEnabled': snoozeEnabled,
        'maxSnoozeCount': maxSnoozeCount,
        'volume': volume,
        'fadeInSeconds': fadeInSeconds,
        'vibrate': vibrate,
        'vibrationIntensity': vibrationIntensity,
        'vibrationPattern': vibrationPattern,
        'silentAlarm': silentAlarm,
        'weekdays': weekdays,
        'oneTimeDate': oneTimeDate?.toIso8601String(),
        'recurrenceEndDate': recurrenceEndDate?.toIso8601String(),
        'groupId': groupId,
        'challengeType': _challengeTypeToJson(challengeType),
        'challengeShakeCount': challengeShakeCount,
        'challengeWalkSteps': challengeWalkSteps,
        'challengeBarcodeValue': challengeBarcodeValue,
        'dawnSimulatorEnabled': dawnSimulatorEnabled,
        'dawnSimulatorDurationMinutes': dawnSimulatorDurationMinutes,
        'dawnSimulatorStartBeforeMinutes': dawnSimulatorStartBeforeMinutes,
        'progressiveSoundPreset': _progressivePresetToJson(progressiveSoundPreset),
        'startVolume': startVolume,
        'useLiveMidi': useLiveMidi,
      };

  static AlarmModel fromJson(Map<String, dynamic> json) {
    final weekdaysRaw = json['weekdays'] as List<dynamic>?;
    List<int> weekdays = weekdaysRaw != null
        ? weekdaysRaw.map((e) => e as int).toList()
        : const [1, 2, 3, 4, 5];
    if (weekdays.isEmpty) weekdays = const [1, 2, 3, 4, 5];
    final patternRaw = json['vibrationPattern'] as List<dynamic>?;
    final vibrationPattern = patternRaw?.map((e) => (e as num).toInt()).toList();

    final rawTarget = json['targetTime'] as String?;
    final targetTime = rawTarget != null ? DateTime.tryParse(rawTarget) : null;
    final rawSmart = (json['smartWakeWindowMinutes'] as num?)?.toInt();
    final smartWake = rawSmart != null
        ? rawSmart.clamp(AppConstants.smartWakeWindowMin, AppConstants.smartWakeWindowMax)
        : 30;
    final rawOneTime = json['oneTimeDate'] as String?;
    final oneTimeDate = rawOneTime != null && rawOneTime.isNotEmpty
        ? DateTime.tryParse(rawOneTime)
        : null;
    final rawEnd = json['recurrenceEndDate'] as String?;
    final recurrenceEndDate = rawEnd != null && rawEnd.isNotEmpty
        ? DateTime.tryParse(rawEnd)
        : null;

    return AlarmModel(
      id: json['id'] as String,
      nativeId: (json['nativeId'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? 'Réveil',
      targetTime: targetTime ?? DateTime.now(),
      smartWakeWindowMinutes: smartWake,
      soundAssetPath: json['soundAssetPath'] as String?,
      enabled: json['enabled'] as bool? ?? true,
      snoozeMinutes: (json['snoozeMinutes'] as num?)?.toInt() ?? 5,
      snoozeEnabled: json['snoozeEnabled'] as bool? ?? true,
      maxSnoozeCount: (json['maxSnoozeCount'] as num?)?.toInt(),
      volume: (json['volume'] as num?)?.toDouble() ?? 0.8,
      fadeInSeconds: (json['fadeInSeconds'] as num?)?.toInt() ?? 30,
      vibrate: json['vibrate'] as bool? ?? true,
      vibrationIntensity: (json['vibrationIntensity'] as num?)?.toDouble() ?? 1.0,
      vibrationPattern: vibrationPattern,
      silentAlarm: json['silentAlarm'] as bool? ?? false,
      weekdays: weekdays,
      oneTimeDate: oneTimeDate,
      recurrenceEndDate: recurrenceEndDate,
      groupId: json['groupId'] as String?,
      challengeType: _challengeTypeFromJson(json['challengeType'] as String?),
      challengeShakeCount: (json['challengeShakeCount'] as num?)?.toInt() ?? 5,
      challengeWalkSteps: (json['challengeWalkSteps'] as num?)?.toInt() ?? 10,
      challengeBarcodeValue: json['challengeBarcodeValue'] as String?,
      dawnSimulatorEnabled: json['dawnSimulatorEnabled'] as bool? ?? false,
      dawnSimulatorDurationMinutes: (json['dawnSimulatorDurationMinutes'] as num?)?.toInt() ?? 20,
      dawnSimulatorStartBeforeMinutes: (json['dawnSimulatorStartBeforeMinutes'] as num?)?.toInt() ?? 25,
      progressiveSoundPreset: _progressivePresetFromJson(json['progressiveSoundPreset'] as String?),
      startVolume: (json['startVolume'] as num?)?.toDouble() ?? 0.0,
      useLiveMidi: json['useLiveMidi'] as bool? ?? false,
    );
  }
}
