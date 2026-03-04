import 'dart:convert';
import 'package:http/http.dart' as http;

/// Contrôle lumière (Philips Hue / Nanoleaf) pour lever de soleil (Premium).
class SmartLightService {
  SmartLightService({this.hueBridgeUrl, this.hueApiKey, this.nanoleafUrl, this.nanoleafToken});

  final String? hueBridgeUrl;
  final String? hueApiKey;
  final String? nanoleafUrl;
  final String? nanoleafToken;

  bool get hasHue => hueBridgeUrl != null && hueApiKey != null;
  bool get hasNanoleaf => nanoleafUrl != null && nanoleafToken != null;

  /// Simule un lever de soleil sur Hue : intensité et température de couleur progressives.
  Future<void> startSunriseHue({int durationMinutes = 30}) async {
    if (!hasHue) return;
    final base = hueBridgeUrl!.endsWith('/') ? hueBridgeUrl! : '${hueBridgeUrl!}/';
    final url = '${base}api/$hueApiKey/lights';
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) return;
      final lights = jsonDecode(res.body) as Map<String, dynamic>;
      for (final id in lights.keys) {
        if (id == 'lastupdated') continue;
        await http.put(
          Uri.parse('${base}api/$hueApiKey/lights/$id/state'),
          body: jsonEncode({
            'on': true,
            'bri': 1,
            'ct': 500,
          }),
        );
      }
      // En production : augmenter bri et ct progressivement sur durationMinutes.
    } catch (_) {}
  }

  /// Allume / éteint Nanoleaf.
  Future<void> setNanoleafOn(bool on) async {
    if (!hasNanoleaf) return;
    try {
      await http.put(
        Uri.parse('$nanoleafUrl/state'),
        headers: {'Authorization': 'Bearer $nanoleafToken'},
        body: jsonEncode({'on': {'value': on}}),
      );
    } catch (_) {}
  }
}
