import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/app_logger.dart';
import '../services/settings_service.dart';

/// Résultat météo courant (Open-Meteo).
///
/// [temperatureCelsius] température, [weatherCode] code WMO,
/// [description] libellé court en français.
class WeatherResult {
  const WeatherResult({
    required this.temperatureCelsius,
    required this.weatherCode,
    required this.description,
  });
  final double temperatureCelsius;
  final int weatherCode;
  final String description;
}

/// Météo via Open-Meteo (gratuit, sans clé API).
///
/// Utilise la position stockée dans [SettingsService] (défaut Paris).
/// Les erreurs sont loguées ; retourne null en cas d'échec ou timeout.
class WeatherService {
  static const _base = 'https://api.open-meteo.com/v1/forecast';

  /// Retourne la météo actuelle pour la position enregistrée (ou Paris par défaut).
  static Future<WeatherResult?> fetchCurrent() async {
    try {
      final lat = await SettingsService.getWeatherLat();
      final lon = await SettingsService.getWeatherLon();
      final url = '$_base?latitude=$lat&longitude=$lon&current=temperature_2m,weather_code';
      final response = await http.get(Uri.parse(url)).timeout(
        const Duration(seconds: 8),
        onTimeout: () => throw Exception('Timeout'),
      );
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      final temp = (current['temperature_2m'] as num?)?.toDouble() ?? 0.0;
      final code = (current['weather_code'] as num?)?.toInt() ?? 0;
      return WeatherResult(
        temperatureCelsius: temp,
        weatherCode: code,
        description: _wmoCodeToDescription(code),
      );
    } catch (e, st) {
      AppLogger.warning('WeatherService.fetchCurrent failed', e);
      AppLogger.debug('WeatherService stack', st);
      return null;
    }
  }

  static String _wmoCodeToDescription(int code) {
    if (code == 0) return 'Ciel dégagé';
    if (code == 1) return 'Plutôt dégagé';
    if (code == 2) return 'Partiellement nuageux';
    if (code == 3) return 'Couvert';
    if (code >= 45 && code <= 48) return 'Brouillard';
    if (code >= 51 && code <= 57) return 'Bruine';
    if (code >= 61 && code <= 67) return 'Pluie';
    if (code >= 71 && code <= 77) return 'Neige';
    if (code >= 80 && code <= 82) return 'Averses';
    if (code >= 85 && code <= 86) return 'Averses de neige';
    if (code >= 95 && code <= 99) return 'Orage';
    return 'Variable';
  }
}
