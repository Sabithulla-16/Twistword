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
    this.onTap,
  });

  final IconData icon;
  final String value;
  final Color? iconColor;
  final String? semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    final chip = Container(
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
    );

    return Semantics(
      label: semanticsLabel ?? value,
      button: onTap != null,
      child: onTap == null
          ? chip
          : InkWell(onTap: onTap, borderRadius: AppRadius.fullAll, child: chip),
    );
  }
}
