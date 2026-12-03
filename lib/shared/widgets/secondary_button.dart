import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';

/// Pill-shaped secondary button for supporting or cancel actions.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.height = 48.0,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final double height;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final enabled = onPressed != null;
    final fg = !enabled ? c.onLocked : (isDestructive ? c.error : c.onSurface);

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: expand ? double.infinity : null,
        height: height,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: enabled ? c.card : c.locked,
            foregroundColor: fg,
            side: BorderSide(
              color: isDestructive && enabled ? c.error : c.border,
              width: 1.5,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.fullAll,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            animationDuration: AppMotion.quick,
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19, color: fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMd.copyWith(
                    fontFamily: AppTextStyles.displayFamily,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
