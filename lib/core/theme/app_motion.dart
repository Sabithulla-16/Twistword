import 'package:flutter/animation.dart';

/// Animation durations and curves used across TwistWord.
abstract final class AppMotion {
  static const Duration quick = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration tileShift = Duration(milliseconds: 450);
  static const Duration loadingPulse = Duration(milliseconds: 1400);
  static const Duration modal = Duration(milliseconds: 280);

  static const Curve tileShiftCurve = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeInOut = Curves.easeInOut;
}
