import 'package:flutter/material.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/colors.dart';

/// Rounded elevated card container used across TwistWord screens.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = AppRadius.xlAll,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final brightness = Theme.of(context).brightness;

    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.card,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? c.border),
        boxShadow: AppShadows.card(brightness),
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: borderRadius, child: content),
    );
  }
}
