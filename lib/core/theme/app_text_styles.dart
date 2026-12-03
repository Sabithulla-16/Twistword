import 'package:flutter/material.dart';

/// Typography roles using Fredoka (display/headline/tiles) and VarelaRound (body/labels).
abstract final class AppTextStyles {
  static const String displayFamily = 'Fredoka';
  static const String bodyFamily = 'VarelaRound';

  static const TextStyle displayLg = TextStyle(
    fontFamily: displayFamily,
    fontSize: 48,
    fontWeight: FontWeight.w700,
    height: 52 / 48,
    letterSpacing: -0.5,
  );

  static const TextStyle displayLgMobile = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 36 / 32,
    letterSpacing: -0.25,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: displayFamily,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 40 / 36,
    letterSpacing: -0.25,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: displayFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 32 / 28,
    letterSpacing: 0,
  );

  static const TextStyle headlineSm = TextStyle(
    fontFamily: displayFamily,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 28 / 22,
    letterSpacing: 0,
  );

  static const TextStyle tileLetter = TextStyle(
    fontFamily: displayFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.0,
    letterSpacing: 0,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 18,
    fontWeight: FontWeight.w400,
    height: 26 / 18,
    letterSpacing: 0.2,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 22 / 15,
    letterSpacing: 0.1,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    letterSpacing: 0.4,
  );

  static TextTheme buildTextTheme(Color primaryText, Color mutedText) {
    return TextTheme(
      displayLarge: displayLg.copyWith(color: primaryText),
      displayMedium: displayLgMobile.copyWith(color: primaryText),
      headlineLarge: headlineLg.copyWith(color: primaryText),
      headlineMedium: headlineMd.copyWith(color: primaryText),
      headlineSmall: headlineSm.copyWith(color: primaryText),
      titleMedium: titleMd.copyWith(color: primaryText),
      bodyLarge: bodyMd.copyWith(color: primaryText, fontSize: 16),
      bodyMedium: bodyMd.copyWith(color: primaryText),
      bodySmall: labelSm.copyWith(color: mutedText),
      labelLarge: titleMd.copyWith(color: primaryText, fontSize: 16),
      labelSmall: labelSm.copyWith(color: mutedText),
    );
  }
}
