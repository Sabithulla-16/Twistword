import 'package:flutter/material.dart';

import 'app_text_styles.dart';
import 'colors.dart';

/// Builds [ThemeData] for Light and Dark modes using identical layout tokens.
abstract final class AppTheme {
  static ThemeData get light =>
      _build(brightness: Brightness.light, colors: TwistColors.light);

  static ThemeData get dark =>
      _build(brightness: Brightness.dark, colors: TwistColors.dark);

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
