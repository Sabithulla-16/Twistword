import 'package:flutter/material.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';

/// Compact pill chip displaying a stat icon and value (e.g. stars or coins).
class StatChip extends StatelessWidget {
  const StatChip({
    super.key,
    required this.icon,
    required this.value,
    this.iconColor,
    this.semanticsLabel,
  });

  final IconData icon;
  final String value;
  final Color? iconColor;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Semantics(
      label: semanticsLabel ?? value,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: AppRadius.fullAll,
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor ?? c.starEarned),
            const SizedBox(width: AppSpacing.xs),
            Text(
              value,
              style: AppTextStyles.bodyMd.copyWith(
                fontFamily: AppTextStyles.displayFamily,
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: c.onCard,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
