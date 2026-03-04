import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../core/app_logger.dart';
import '../services/settings_service.dart';

/// Résultat du calcul de trajet.
class TravelResult {
  const TravelResult({
    required this.durationMinutes,
    required this.destinationLabel,
  });
  final int durationMinutes;
  final String destinationLabel;
}

/// Calcule le temps de trajet (géocodage Nominatim + itinéraire OSRM).
class TravelService {
  static const _nominatimBase = 'https://nominatim.openstreetmap.org/search';
  static const _osrmBase = 'https://router.project-osrm.org/route/v1/driving';
  static const _userAgent = 'MeloClock/1.0';

  /// Retourne le temps de trajet en minutes, ou null en cas d'erreur.
  static Future<TravelResult?> getTravelTime() async {
    try {
      final destType = await SettingsService.getDestinationType();
      final destAddress = await SettingsService.getDestinationAddress();
      if (destType == null || destAddress == null || destAddress.isEmpty) {
        return null;
      }
      final destCoords = await _geocode(destAddress);
      if (destCoords == null) return null;

      double? originLon;
      double? originLat;
      final homeAddress = await SettingsService.getHomeAddress();
      if (homeAddress != null && homeAddress.isNotEmpty) {
        final home = await _geocode(homeAddress);
        if (home != null) {
          originLat = home.$1;
          originLon = home.$2;
        }
      }
      if (originLat == null || originLon == null) {
        final pos = await _getCurrentPosition();
        if (pos == null) return null;
        originLat = pos.$1;
        originLon = pos.$2;
      }

      final durationSeconds = await _getRouteDuration(originLon, originLat, destCoords.$2, destCoords.$1);
      if (durationSeconds == null) return null;

      final label = _destinationTypeLabel(destType);
      return TravelResult(
        durationMinutes: (durationSeconds / 60).round(),
        destinationLabel: label,
      );
    } catch (e, st) {
      AppLogger.warning('TravelService.getTravelTime failed', e);
      AppLogger.debug('TravelService.getTravelTime stack', st);
      return null;
    }
  }

  static String _destinationTypeLabel(String type) {
    switch (type) {
      case 'school': return 'École';
      case 'university': return 'Fac';
      case 'work': return 'Travail';
      default: return type;
    }
  }

  /// Geocode une adresse → (lat, lon). Nominatim exige un User-Agent.
  static Future<(double, double)?> _geocode(String address) async {
    try {
      final url = Uri.parse('$_nominatimBase?q=${Uri.encodeComponent(address)}&format=json&limit=1');
      final response = await http.get(url, headers: {'User-Agent': _userAgent}).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('Timeout'),
      );
      if (response.statusCode != 200) return null;
      final list = jsonDecode(response.body) as List<dynamic>;
      if (list.isEmpty) return null;
      final item = list.first as Map<String, dynamic>;
      final lat = (item['lat'] as num?)?.toDouble();
      final lon = (item['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) return null;
      return (lat, lon);
    } catch (e) {
      AppLogger.warning('TravelService._geocode failed', e);
      return null;
    }
  }

  static Future<(double, double)?> _getCurrentPosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 8)),
      );
      return (pos.latitude, pos.longitude);
    } catch (e) {
      AppLogger.warning('TravelService._getCurrentPosition failed', e);
      return null;
    }
  }

  /// OSRM: coordinates = lon,lat;lon,lat. Returns duration in seconds.
  static Future<double?> _getRouteDuration(double fromLon, double fromLat, double toLon, double toLat) async {
    try {
      final coords = '${fromLon.toStringAsFixed(5)},${fromLat.toStringAsFixed(5)};${toLon.toStringAsFixed(5)},${toLat.toStringAsFixed(5)}';
      final url = Uri.parse('$_osrmBase/$coords?overview=false');
      final response = await http.get(url).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('Timeout'),
      );
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['code'] != 'Ok') return null;
      final routes = json['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;
      final duration = (routes.first as Map<String, dynamic>)['duration'] as num?;
      return duration?.toDouble();
    } catch (e) {
      AppLogger.warning('TravelService._getRouteDuration failed', e);
      return null;
    }
  }
}