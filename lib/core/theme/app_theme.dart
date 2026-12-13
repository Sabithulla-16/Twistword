import 'package:flutter/material.dart';

import 'app_text_styles.dart';
import 'colors.dart';

/// Available unlockable color palettes in TwistWord Store.
class AppThemePalette {
  const AppThemePalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.lightPrimary,
    required this.darkPrimary,
    required this.secondary,
    required this.lightSurface,
    required this.darkSurface,
    required this.lightAccent,
    required this.darkAccent,
  });

  final String id;
  final String name;
  final String subtitle;
  final Color lightPrimary;
  final Color darkPrimary;
  final Color secondary;
  final Color lightSurface;
  final Color darkSurface;
  final Color lightAccent;
  final Color darkAccent;
}

/// Builds [ThemeData] for Light and Dark modes using identical layout tokens.
abstract final class AppTheme {
  static const List<AppThemePalette> palettes = [
    AppThemePalette(
      id: 'classic',
      name: 'Classic Coral',
      subtitle: 'Warm cream & coral',
      lightPrimary: Color(0xFFFF6B5E),
      darkPrimary: Color(0xFFFF796E),
      secondary: Color(0xFFFFA45B),
      lightSurface: Color(0xFFFFE9D6),
      darkSurface: Color(0xFF24282D),
      lightAccent: Color(0xFF263859),
      darkAccent: Color(0xFFF4F5EF),
    ),
    AppThemePalette(
      id: 'ocean',
      name: 'Ocean Breeze',
      subtitle: 'Crisp sky & deep navy',
      lightPrimary: Color(0xFF0EA5E9),
      darkPrimary: Color(0xFF38BDF8),
      secondary: Color(0xFF14B8A6),
      lightSurface: Color(0xFFE0F2FE),
      darkSurface: Color(0xFF1E293B),
      lightAccent: Color(0xFF0F172A),
      darkAccent: Color(0xFFE0F2FE),
    ),
    AppThemePalette(
      id: 'forest',
      name: 'Forest Sage',
      subtitle: 'Fresh emerald & moss',
      lightPrimary: Color(0xFF10B981),
      darkPrimary: Color(0xFF34D399),
      secondary: Color(0xFFF59E0B),
      lightSurface: Color(0xFFD1FAE5),
      darkSurface: Color(0xFF1B2A24),
      lightAccent: Color(0xFF064E3B),
      darkAccent: Color(0xFFECFDF5),
    ),
    AppThemePalette(
      id: 'sunset',
      name: 'Sunset Glow',
      subtitle: 'Tangerine & plum',
      lightPrimary: Color(0xFFF97316),
      darkPrimary: Color(0xFFFB923C),
      secondary: Color(0xFFA855F7),
      lightSurface: Color(0xFFFFEDD5),
      darkSurface: Color(0xFF2B2028),
      lightAccent: Color(0xFF581C87),
      darkAccent: Color(0xFFFAF5FF),
    ),
  ];

  static AppThemePalette paletteById(String id) =>
      palettes.firstWhere((p) => p.id == id, orElse: () => palettes.first);

  static ThemeData get light => lightFor('classic');
  static ThemeData get dark => darkFor('classic');

  static ThemeData lightFor(String paletteId) {
    final p = paletteById(paletteId);
    final colors = p.id == 'classic'
        ? TwistColors.light
        : TwistColors.light.copyWith(
            primary: p.lightPrimary,
            secondary: p.secondary,
            surface: p.lightSurface,
            accent: p.lightAccent,
          );
    return _build(brightness: Brightness.light, colors: colors);
  }

  static ThemeData darkFor(String paletteId) {
    final p = paletteById(paletteId);
    final colors = p.id == 'classic'
        ? TwistColors.dark
        : TwistColors.dark.copyWith(
            primary: p.darkPrimary,
            secondary: p.secondary,
            surface: p.darkSurface,
            accent: p.darkAccent,
          );
    return _build(brightness: Brightness.dark, colors: colors);
  }

  static ThemeData _build({
    required Brightness brightness,
    required TwistColors colors,
  }) {
    final textTheme = AppTextStyles.buildTextTheme(
      colors.onBackground,
      colors.muted,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTextStyles.bodyFamily,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.secondary,
        onSecondary: colors.onSecondary,
        error: colors.error,
        onError: colors.onError,
        surface: colors.card,
        onSurface: colors.onCard,
      ),
      textTheme: textTheme,
      dividerColor: colors.border,
      extensions: [colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.onBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
    );
  }
}
