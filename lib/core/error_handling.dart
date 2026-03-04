import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'app_logger.dart';

/// Gestion des erreurs à l'échelle de l'app : message non effrayant pour l'utilisateur,
/// détail technique optionnel pour le support.
void setupGlobalErrorHandling() {
  FlutterError.onError = (FlutterErrorDetails details) {
    AppLogger.error('FlutterError', details.exception, details.stack);
    // Mode ultra-verbose : stack complet sur la console
    debugPrint('═══ FlutterError.onError ═══');
    debugPrint('library: ${details.library}');
    debugPrint('context: ${details.context}');
    debugPrint('exception: ${details.exception}');
    debugPrint('stack:\n${details.stack}');
    debugPrint('═══════════════════════════');
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: AppTheme.surfaceCard,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline_rounded, size: 48, color: AppTheme.onSurfaceMuted),
              const SizedBox(height: 16),
              Text(
                'Une erreur inattendue s\'est produite.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Vous pouvez fermer cette page ou redémarrer l\'application.',
                style: TextStyle(fontSize: 14, color: AppTheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.onSurfaceMuted.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  _shortCode(details.exception),
                  style: TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: AppTheme.onSurfaceMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  };
}

String _shortCode(Object exception) {
  final s = exception.toString();
  if (s.length <= 120) return s;
  return '${s.substring(0, 117)}...';
}
