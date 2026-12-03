import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/colors.dart';

/// Displays 0–3 stars with earned gold and unearned muted styling.
class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.stars,
    this.maxStars = 3,
    this.size = 22.0,
    this.spacing = AppSpacing.xs,
  });

  final int stars;
  final int maxStars;
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final clamped = stars.clamp(0, maxStars);

    return Semantics(
      label: '$clamped of $maxStars stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxStars, (index) {
          final earned = index < clamped;
          return Padding(
            padding: EdgeInsets.only(right: index < maxStars - 1 ? spacing : 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                earned ? Icons.star_rounded : Icons.star_outline_rounded,
                key: ValueKey<bool>(earned),
                size: size,
                color: earned ? c.starEarned : c.starUnearned,
              ),
            ),
          );
        }),
      ),
    );
  }
}
