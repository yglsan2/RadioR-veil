import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/app_logger.dart';

/// Résultat d'une recherche de ville (API Open-Meteo Geocoding).
class GeocodingResult {
  const GeocodingResult({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.countryCode,
    this.admin1,
  });
  final String name;
  final double latitude;
  final double longitude;
  final String? countryCode;
  final String? admin1;

  /// Libellé court pour l'affichage (ex. "Paris, Île-de-France" ou "Lyon, FR").
  String get displayLabel {
    if (admin1 != null && admin1!.isNotEmpty) return '$name, $admin1';
    if (countryCode != null && countryCode!.isNotEmpty) return '$name ($countryCode)';
    return name;
  }
}

/// Géocodage via Open-Meteo (gratuit, sans clé).
class GeocodingService {
  static const _base = 'https://geocoding-api.open-meteo.com/v1/search';

  /// Recherche des villes par nom (3+ caractères). Retourne au plus 15 résultats.
  static Future<List<GeocodingResult>> search(String query) async {
    final q = query.trim();
    if (q.length < 2) return [];
    try {
      final url = Uri.parse('$_base?name=${Uri.encodeComponent(q)}&count=15&language=fr');
      final response = await http.get(url).timeout(
        const Duration(seconds: 6),
        onTimeout: () => throw Exception('Timeout'),
      );
      if (response.statusCode != 200) return [];
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final list = json['results'] as List<dynamic>?;
      if (list == null) return [];
      return list.map((e) {
        final m = e as Map<String, dynamic>;
        return GeocodingResult(
          name: m['name'] as String? ?? '',
          latitude: (m['latitude'] as num?)?.toDouble() ?? 0,
          longitude: (m['longitude'] as num?)?.toDouble() ?? 0,
          countryCode: m['country_code'] as String?,
          admin1: m['admin1'] as String?,
        );
      }).where((r) => r.name.isNotEmpty).toList();
    } catch (e, st) {
      AppLogger.warning('GeocodingService.search failed', e);
      AppLogger.debug('GeocodingService stack', st);
      return [];
    }
  }
}
