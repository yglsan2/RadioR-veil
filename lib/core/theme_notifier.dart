import 'package:flutter/material.dart';
import '../services/settings_service.dart';

/// Notifier du thème affichage (Premium). Déclenche un rebuild quand le thème change.
class ThemeNotifier extends ChangeNotifier {
  ThemeNotifier() {
    _load();
  }

  String _themeId = 'nuit_douce';
  String get themeId => _themeId;

  Future<void> _load() async {
    _themeId = await SettingsService.getThemeId();
    notifyListeners();
  }

  Future<void> setThemeId(String id) async {
    if (_themeId == id) return;
    await SettingsService.setThemeId(id);
    _themeId = id;
    notifyListeners();
  }
}
