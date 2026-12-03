import 'package:flutter/material.dart';

/// Semantic color tokens for TwistWord's Light and Dark themes.
///
/// Sourced from the Stitch Design System so both modes share identical layout
/// geometry and only swap color tokens.
@immutable
class TwistColors extends ThemeExtension<TwistColors> {
  const TwistColors({
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.onSurface,
    required this.card,
    required this.onCard,
    required this.tile,
    required this.onTile,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.accent,
    required this.onAccent,
    required this.completed,
    required this.onCompleted,
    required this.locked,
    required this.onLocked,
    required this.success,
    required this.onSuccess,
    required this.error,
    required this.onError,
    required this.muted,
    required this.starEarned,
    required this.starUnearned,
    required this.border,
  });

  final Color background;
  final Color onBackground;
  final Color surface;
  final Color onSurface;
  final Color card;
  final Color onCard;
  final Color tile;
  final Color onTile;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;
  final Color accent;
  final Color onAccent;
  final Color completed;
  final Color onCompleted;
  final Color locked;
  final Color onLocked;
  final Color success;
  final Color onSuccess;
  final Color error;
  final Color onError;
  final Color muted;
  final Color starEarned;
  final Color starUnearned;
  final Color border;

  static const TwistColors light = TwistColors(
    background: Color(0xFFFFF8F1),
    onBackground: Color(0xFF202B42),
    surface: Color(0xFFFFE9D6),
    onSurface: Color(0xFF202B42),
    card: Color(0xFFFFFFFF),
    onCard: Color(0xFF202B42),
    tile: Color(0xFFFFFFFF),
    onTile: Color(0xFF202B42),
    primary: Color(0xFFFF6B5E),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFFFA45B),
    onSecondary: Color(0xFF202B42),
    accent: Color(0xFF263859),
    onAccent: Color(0xFFFFFFFF),
    completed: Color(0xFFD9F3E5),
    onCompleted: Color(0xFF202B42),
    locked: Color(0xFFEDEBE8),
    onLocked: Color(0xFF5A657C),
    success: Color(0xFF22A06B),
    onSuccess: Color(0xFFFFFFFF),
    error: Color(0xFFE85B5B),
    onError: Color(0xFFFFFFFF),
    muted: Color(0xFF5A657C),
    starEarned: Color(0xFFFBBF24),
    starUnearned: Color(0xFFD6D3D1),
    border: Color(0xFFF0DFCE),
  );

  static const TwistColors dark = TwistColors(
    background: Color(0xFF17191C),
    onBackground: Color(0xFFF8FAFC),
    surface: Color(0xFF24282D),
    onSurface: Color(0xFFF8FAFC),
    card: Color(0xFF24282D),
    onCard: Color(0xFFF8FAFC),
    tile: Color(0xFF30353C),
    onTile: Color(0xFFF8FAFC),
    primary: Color(0xFFFF796E),
    onPrimary: Color(0xFF17191C),
    secondary: Color(0xFFFFA45B),
    onSecondary: Color(0xFF202B42),
    accent: Color(0xFFF4F5EF),
    onAccent: Color(0xFF17191C),
    completed: Color(0xFF25483C),
    onCompleted: Color(0xFFF8FAFC),
    locked: Color(0xFF303238),
    onLocked: Color(0xFF94A3B8),
    success: Color(0xFF4ADE80),
    onSuccess: Color(0xFF17191C),
    error: Color(0xFFF87171),
    onError: Color(0xFF17191C),
    muted: Color(0xFF94A3B8),
    starEarned: Color(0xFFFBBF24),
    starUnearned: Color(0xFF62666D),
    border: Color(0xFF363C44),
  );

  @override
  TwistColors copyWith({
    Color? background,
    Color? onBackground,
    Color? surface,
    Color? onSurface,
    Color? card,
    Color? onCard,
    Color? tile,
    Color? onTile,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? onSecondary,
    Color? accent,
    Color? onAccent,
    Color? completed,
    Color? onCompleted,
    Color? locked,
    Color? onLocked,
    Color? success,
    Color? onSuccess,
    Color? error,
    Color? onError,
    Color? muted,
    Color? starEarned,
    Color? starUnearned,
    Color? border,
  }) {
    return TwistColors(
      background: background ?? this.background,
      onBackground: onBackground ?? this.onBackground,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      card: card ?? this.card,
      onCard: onCard ?? this.onCard,
      tile: tile ?? this.tile,
      onTile: onTile ?? this.onTile,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      completed: completed ?? this.completed,
      onCompleted: onCompleted ?? this.onCompleted,
      locked: locked ?? this.locked,
      onLocked: onLocked ?? this.onLocked,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      muted: muted ?? this.muted,
      starEarned: starEarned ?? this.starEarned,
      starUnearned: starUnearned ?? this.starUnearned,
      border: border ?? this.border,
    );
  }

  @override
  TwistColors lerp(TwistColors? other, double t) {
    if (other is! TwistColors) return this;
    return TwistColors(
      background: Color.lerp(background, other.background, t)!,
      onBackground: Color.lerp(onBackground, other.onBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      card: Color.lerp(card, other.card, t)!,
      onCard: Color.lerp(onCard, other.onCard, t)!,
      tile: Color.lerp(tile, other.tile, t)!,
      onTile: Color.lerp(onTile, other.onTile, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      completed: Color.lerp(completed, other.completed, t)!,
      onCompleted: Color.lerp(onCompleted, other.onCompleted, t)!,
      locked: Color.lerp(locked, other.locked, t)!,
      onLocked: Color.lerp(onLocked, other.onLocked, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      starEarned: Color.lerp(starEarned, other.starEarned, t)!,
      starUnearned: Color.lerp(starUnearned, other.starUnearned, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

extension TwistColorsX on BuildContext {
  TwistColors get twistColors =>
      Theme.of(this).extension<TwistColors>() ?? TwistColors.light;
}
