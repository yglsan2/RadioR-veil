import 'package:flutter/material.dart';

/// Thème MeloClock — style pro et moderne, adapté au réveil.
///
/// Thèmes : Nuit douce (défaut), Bleu aurore, Clair.
/// Plus de noir pur : fonds bleu-gris ou clairs pour un rendu moins glauque.
class AppTheme {
  AppTheme._();

  static const double radiusCard = 16.0;
  static const double radiusButton = 14.0;
  static const double minTouchTarget = 48.0;
  static const double screenPaddingH = 20.0;
  static const double screenPaddingV = 16.0;

  /// IDs des thèmes (Premium).
  static const String idNuitDouce = 'nuit_douce';
  static const String idBleuAurore = 'bleu_aurore';
  static const String idClair = 'clair';

  static const List<String> themeIds = [idNuitDouce, idBleuAurore, idClair];

  static String labelForThemeId(String id) {
    switch (id) {
      case idNuitDouce:
        return 'Nuit douce';
      case idBleuAurore:
        return 'Bleu aurore';
      case idClair:
        return 'Clair';
      default:
        return 'Nuit douce';
    }
  }

  /// Retourne le thème correspondant à [themeId]. Défaut : nuit_douce.
  static ThemeData fromId(String themeId) {
    switch (themeId) {
      case idBleuAurore:
        return bleuAurore;
      case idClair:
        return clair;
      default:
        return nuitDouce;
    }
  }

  // ——— Nuit douce : bleu-gris profond, pro, pas de noir pur
  static const Color _ndBg = Color(0xFF12161C);
  static const Color _ndSurface = Color(0xFF1A1F28);
  static const Color _ndElevated = Color(0xFF242B36);
  static const Color _ndPrimary = Color(0xFF3B82F6);
  static const Color _ndOnSurface = Color(0xFFF0F2F5);
  static const Color _ndOnVariant = Color(0xFFB8BEC8);
  static const Color _ndMuted = Color(0xFF6B7280);
  static const Color _ndSuccess = Color(0xFF22C55E);
  static const Color _ndDestructive = Color(0xFFEF4444);

  static ThemeData get nuitDouce => _buildDark(
    background: _ndBg,
    surfaceCard: _ndSurface,
    surfaceElevated: _ndElevated,
    primary: _ndPrimary,
    onSurface: _ndOnSurface,
    onSurfaceVariant: _ndOnVariant,
    onSurfaceMuted: _ndMuted,
    success: _ndSuccess,
    destructive: _ndDestructive,
  );

  // ——— Bleu aurore : chaud, lever de soleil
  static const Color _baBg = Color(0xFF1A1822);
  static const Color _baSurface = Color(0xFF252030);
  static const Color _baElevated = Color(0xFF2E2A3C);
  static const Color _baPrimary = Color(0xFFF59E0B);
  static const Color _baOnSurface = Color(0xFFF5F0E8);
  static const Color _baOnVariant = Color(0xFFC4B8A8);
  static const Color _baMuted = Color(0xFF8B7E6E);
  static const Color _baSuccess = Color(0xFF34D399);
  static const Color _baDestructive = Color(0xFFF87171);

  static ThemeData get bleuAurore => _buildDark(
    background: _baBg,
    surfaceCard: _baSurface,
    surfaceElevated: _baElevated,
    primary: _baPrimary,
    onSurface: _baOnSurface,
    onSurfaceVariant: _baOnVariant,
    onSurfaceMuted: _baMuted,
    success: _baSuccess,
    destructive: _baDestructive,
  );

  // ——— Clair : mode jour, doux
  static const Color _clBg = Color(0xFFF5F6F8);
  static const Color _clSurface = Color(0xFFFFFFFF);
  static const Color _clElevated = Color(0xFFE8EAED);
  static const Color _clPrimary = Color(0xFF2563EB);
  static const Color _clOnSurface = Color(0xFF1A1D21);
  static const Color _clOnVariant = Color(0xFF5F6368);
  static const Color _clMuted = Color(0xFF9AA0A6);
  static const Color _clSuccess = Color(0xFF16A34A);
  static const Color _clDestructive = Color(0xFFDC2626);

  static ThemeData get clair => _buildLight(
    background: _clBg,
    surfaceCard: _clSurface,
    surfaceElevated: _clElevated,
    primary: _clPrimary,
    onSurface: _clOnSurface,
    onSurfaceVariant: _clOnVariant,
    onSurfaceMuted: _clMuted,
    success: _clSuccess,
    destructive: _clDestructive,
  );

  static ThemeData _buildDark({
    required Color background,
    required Color surfaceCard,
    required Color surfaceElevated,
    required Color primary,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color onSurfaceMuted,
    required Color success,
    required Color destructive,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: primary,
        onPrimary: Colors.white,
        primaryContainer: primary.withValues(alpha: 0.25),
        surface: background,
        onSurface: onSurface,
        surfaceContainerHighest: surfaceCard,
        error: destructive,
        onError: Colors.white,
        outline: onSurfaceMuted.withValues(alpha: 0.5),
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: onSurface, size: 28),
        titleTextStyle: TextStyle(color: onSurface, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusButton)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusButton)),
          side: BorderSide(color: onSurfaceMuted.withValues(alpha: 0.5)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return onSurfaceMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary.withValues(alpha: 0.4);
          return surfaceElevated;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: surfaceElevated,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: onSurfaceMuted.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: TextStyle(color: onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
        titleTextStyle: TextStyle(color: onSurface, fontSize: 17, fontWeight: FontWeight.w600),
        contentTextStyle: TextStyle(color: onSurfaceVariant, fontSize: 15),
      ),
    );
  }

  static ThemeData _buildLight({
    required Color background,
    required Color surfaceCard,
    required Color surfaceElevated,
    required Color primary,
    required Color onSurface,
    required Color onSurfaceVariant,
    required Color onSurfaceMuted,
    required Color success,
    required Color destructive,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primary,
        onPrimary: Colors.white,
        primaryContainer: primary.withValues(alpha: 0.15),
        surface: background,
        onSurface: onSurface,
        surfaceContainerHighest: surfaceCard,
        error: destructive,
        onError: Colors.white,
        outline: onSurfaceMuted.withValues(alpha: 0.6),
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: onSurface, size: 28),
        titleTextStyle: TextStyle(color: onSurface, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusButton)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusButton)),
          side: BorderSide(color: onSurfaceMuted.withValues(alpha: 0.6)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(minTouchTarget, minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return onSurfaceMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary.withValues(alpha: 0.4);
          return surfaceElevated;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: surfaceElevated,
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: onSurfaceMuted.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: TextStyle(color: onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
        titleTextStyle: TextStyle(color: onSurface, fontSize: 17, fontWeight: FontWeight.w600),
        contentTextStyle: TextStyle(color: onSurfaceVariant, fontSize: 15),
      ),
    );
  }

  /// Thème par défaut (nuit douce). Pour les couleurs directes dans le code, on utilise le thème courant via Theme.of(context).
  static ThemeData get dark => nuitDouce;

  /// Décoration de fond (défaut). Préférer Theme.of(context).colorScheme.surface pour suivre le thème choisi.
  static BoxDecoration get backgroundGradient => const BoxDecoration(color: _ndBg);

  // Couleurs statiques (défaut Nuit douce) — pour compatibilité. En Premium avec thème personnalisé, utiliser Theme.of(context).
  static const Color primary = _ndPrimary;
  static const Color surfaceCard = _ndSurface;
  static const Color surfaceElevated = _ndElevated;
  static const Color onSurface = _ndOnSurface;
  static const Color onSurfaceVariant = _ndOnVariant;
  static const Color onSurfaceMuted = _ndMuted;
  static const Color success = _ndSuccess;
  static const Color destructive = _ndDestructive;
}
