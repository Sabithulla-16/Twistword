import 'package:flutter/material.dart';

/// Elevation and shadow presets matching the Stitch design system.
abstract final class AppShadows {
  static List<BoxShadow> tile(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x73000000),
          blurRadius: 28,
          offset: Offset(0, 12),
          spreadRadius: -6,
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x1F263859),
        blurRadius: 24,
        offset: Offset(0, 10),
        spreadRadius: -6,
      ),
      BoxShadow(
        color: Color(0x24FFA45B),
        blurRadius: 10,
        offset: Offset(0, 4),
        spreadRadius: -2,
      ),
    ];
  }

  static List<BoxShadow> card(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x66000000),
          blurRadius: 24,
          offset: Offset(0, 10),
          spreadRadius: -6,
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x14263859),
        blurRadius: 20,
        offset: Offset(0, 8),
        spreadRadius: -4,
      ),
    ];
  }

  static List<BoxShadow> primaryButton(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const [
        BoxShadow(
          color: Color(0x73000000),
          blurRadius: 28,
          offset: Offset(0, 12),
          spreadRadius: -6,
        ),
      ];
    }
    return const [
      BoxShadow(
        color: Color(0x59FF6B5E),
        blurRadius: 24,
        offset: Offset(0, 10),
        spreadRadius: -6,
      ),
    ];
  }
}
