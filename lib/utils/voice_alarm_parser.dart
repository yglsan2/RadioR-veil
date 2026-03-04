import 'package:flutter/material.dart';

/// Résultat du parsing vocal : heure et optionnellement « demain ».
class VoiceAlarmResult {
  const VoiceAlarmResult({required this.time, this.tomorrow = false});
  final TimeOfDay time;
  final bool tomorrow;
}

/// Parse des phrases françaises pour créer un réveil : "7h", "7h30", "demain 8h", etc.
class VoiceAlarmParser {
  /// Retourne [VoiceAlarmResult] si [text] contient une heure reconnue, sinon null.
  static VoiceAlarmResult? parse(String text) {
    if (text.isEmpty) return null;
    final lower = text.trim().toLowerCase();
    final tomorrow = lower.contains('demain');

    // Regex: 1-2 chiffres pour l'heure, optionnel "h" ou "heure(s)", optionnel ":" ou "h" + 1-2 chiffres pour les minutes
    final hourMin = RegExp(r'(\d{1,2})\s*(?:h|heure(?:s)?|:)\s*(\d{1,2})?');
    final match = hourMin.firstMatch(lower);
    if (match == null) return null;

    final hour = int.tryParse(match.group(1) ?? '');
    if (hour == null || hour < 0 || hour > 23) return null;

    int minute = 0;
    final minStr = match.group(2);
    if (minStr != null && minStr.isNotEmpty) {
      minute = int.tryParse(minStr) ?? 0;
      if (minute < 0 || minute > 59) minute = 0;
    }

    return VoiceAlarmResult(
      time: TimeOfDay(hour: hour, minute: minute),
      tomorrow: tomorrow,
    );
  }
}
