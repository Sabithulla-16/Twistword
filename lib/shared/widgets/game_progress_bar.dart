import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/colors.dart';

/// Animated rounded progress bar used for level goals and chapter progress.
class GameProgressBar extends StatelessWidget {
  const GameProgressBar({
    super.key,
    required this.value,
    this.height = 10.0,
    this.fillColor,
    this.trackColor,
  });

  /// Normalized progress in [0.0, 1.0].
  final double value;
  final double height;
  final Color? fillColor;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final clamped = value.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: AppRadius.fullAll,
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor ?? c.surface,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: clamped),
          duration: AppMotion.normal,
          curve: AppMotion.easeOut,
          builder: (context, animValue, _) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: animValue,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor ?? c.primary,
                  borderRadius: AppRadius.fullAll,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
