import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_logger.dart';
import '../models/composer_score.dart';
import 'composer_wav_renderer.dart';

/// Entrée d'une sonnerie personnalisée (importée par l'utilisateur).
///
/// [id] identifiant unique, [label] nom affiché, [filePath] chemin du fichier copié.
class CustomRingtone {
  CustomRingtone({required this.id, required this.label, required this.filePath});
  final String id;
  final String label;
  final String filePath;

  Map<String, dynamic> toJson() => {'id': id, 'label': label, 'filePath': filePath};
  static CustomRingtone fromJson(Map<String, dynamic> json) => CustomRingtone(
        id: json['id'] as String,
        label: json['label'] as String,
        filePath: json['filePath'] as String,
      );
}

/// Stockage des sonneries importées : liste en SharedPreferences et copie des fichiers
/// dans le répertoire documents de l'application.
class RingtoneStorageService {
  static const String _keyList = 'smart_wake_custom_ringtones';

  /// Retourne le répertoire où sont copiées les sonneries importées.
  /// Crée le répertoire s'il n'existe pas.
  static Future<Directory> _ringtoneDir() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final dir = Directory('${appDir.path}/ringtones');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (e, st) {
      AppLogger.error('RingtoneStorageService._ringtoneDir failed', e, st);
      rethrow;
    }
  }

  /// Liste des sonneries importées (label + chemin fichier).
  /// Retourne une liste vide en cas d'erreur ou de données absentes.
  static Future<List<CustomRingtone>> getCustomRingtones() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyList);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => CustomRingtone.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      AppLogger.warning('getCustomRingtones failed', e);
      AppLogger.debug('getCustomRingtones stack', st);
      return [];
    }
  }

  /// Importe un fichier audio : copie dans le dossier app et ajoute à la liste.
  ///
  /// [sourcePath] chemin du fichier sélectionné, [label] nom affiché.
  /// Retourne le chemin du fichier copié (à utiliser comme soundAssetPath) ou null en cas d'erreur.
  static Future<String?> importRingtone(String sourcePath, String label) async {
    try {
      final file = File(sourcePath);
      if (!await file.exists()) {
        AppLogger.warning('importRingtone: file not found', sourcePath);
        return null;
      }
      final dir = await _ringtoneDir();
      final name = '${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
      final dest = File('${dir.path}/$name');
      await file.copy(dest.path);
      final id = 'custom_$name';
      final ringtone = CustomRingtone(id: id, label: label, filePath: dest.path);
      final list = await getCustomRingtones();
      list.add(ringtone);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _keyList, jsonEncode(list.map((e) => e.toJson()).toList()));
      AppLogger.info('importRingtone', label);
      return dest.path;
    } catch (e, st) {
      AppLogger.error('importRingtone failed', e, st);
      return null;
    }
  }

  /// Enregistre une sonnerie composée (Compositeur) : rend la partition en WAV et l'ajoute à la liste.
  /// Retourne le chemin du fichier créé ou null en cas d'erreur.
  static Future<String?> saveComposedRingtone(ComposerScore score, String label) async {
    try {
      final dir = await _ringtoneDir();
      final name = 'composed_${DateTime.now().millisecondsSinceEpoch}.wav';
      final dest = File('${dir.path}/$name');
      final path = await ComposerWavRenderer.renderToFile(score, dest.path);
      if (path == null) return null;
      final id = 'custom_$name';
      final ringtone = CustomRingtone(id: id, label: label, filePath: path);
      final list = await getCustomRingtones();
      list.add(ringtone);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _keyList, jsonEncode(list.map((e) => e.toJson()).toList()));
      AppLogger.info('saveComposedRingtone', label);
      return path;
    } catch (e, st) {
      AppLogger.error('saveComposedRingtone failed', e, st);
      return null;
    }
  }

  /// Supprime une sonnerie personnalisée de la liste (le fichier peut rester sur disque).
  /// Ne lance pas d'exception ; les erreurs sont loguées.
  static Future<void> removeCustomRingtone(String id) async {
    try {
      final list = await getCustomRingtones();
      list.removeWhere((r) => r.id == id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _keyList, jsonEncode(list.map((e) => e.toJson()).toList()));
      AppLogger.debug('removeCustomRingtone', id);
    } catch (e, st) {
      AppLogger.error('removeCustomRingtone failed', e, st);
    }
  }
}
