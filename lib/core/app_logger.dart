import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// Logger centralisé pour MeloClock.
///
/// Utilise [developer.log] pour un tagging cohérent et la possibilité
/// de filtrer dans les outils de debug. En release, les logs restent
/// éditables via [AppLogger.level].
/// Si [ultraVerbose] est true, chaque log est aussi envoyé à [debugPrint].
class AppLogger {
  AppLogger._();

  static const String _tag = 'MeloClock';

  /// Niveau de log (0=rien, 1=error, 2=warning, 3=info, 4=debug, 5=verbose).
  static int level = 5;

  /// Mode ultra-verbose : tous les logs passent aussi par [debugPrint] pour la console.
  /// À désactiver en release si besoin.
  static bool ultraVerbose = true;

  /// Force l'affichage en console même si [ultraVerbose] est false (pour debug engrenage).
  static bool forceConsole = true;

  static void _toConsole(String levelLabel, String message, [Object? detail, StackTrace? st]) {
    if (!ultraVerbose && !forceConsole) return;
    debugPrint('[$_tag][$levelLabel] $message${detail != null ? ' | $detail' : ''}');
    if (st != null) debugPrint('[$_tag][$levelLabel] stack:\n$st');
  }

  /// Log une erreur (stack trace optionnel).
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    if (level < 1) return;
    final text = error != null ? '$message | $error' : message;
    developer.log(text, name: _tag, level: 1000, error: error, stackTrace: stackTrace);
    _toConsole('ERROR', message, error, stackTrace);
  }

  /// Log un avertissement.
  static void warning(String message, [Object? detail]) {
    if (level < 2) return;
    developer.log(
      detail != null ? '$message | $detail' : message,
      name: _tag,
      level: 900,
    );
    _toConsole('WARN', message, detail);
  }

  /// Log une info (flux métier important).
  static void info(String message, [Object? detail]) {
    if (level < 3) return;
    developer.log(
      detail != null ? '$message | $detail' : message,
      name: _tag,
      level: 800,
    );
    _toConsole('INFO', message, detail);
  }

  /// Log debug (détails techniques).
  static void debug(String message, [Object? detail]) {
    if (level < 4) return;
    developer.log(
      detail != null ? '$message | $detail' : message,
      name: _tag,
      level: 500,
    );
    _toConsole('DEBUG', message, detail);
  }

  /// Log verbose (trace d’exécution, entrées/sorties). Utilisé pour la méthode des 4 trys.
  static void verbose(String message, [Object? detail]) {
    if (level < 5) return;
    developer.log(
      detail != null ? '$message | $detail' : message,
      name: _tag,
      level: 400,
    );
    _toConsole('VERBOSE', message, detail);
  }
}
