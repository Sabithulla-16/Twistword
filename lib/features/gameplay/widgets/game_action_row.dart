import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';

/// Helper action controls (Hint, Shuffle, Undo) with remaining count badges.
class GameActionRow extends StatelessWidget {
  const GameActionRow({
    super.key,
    required this.hintsLeft,
    required this.shufflesLeft,
    required this.undosLeft,
    required this.canUndo,
    required this.locked,
    required this.onHint,
    required this.onShuffle,
    required this.onUndo,
  });

  final int hintsLeft;
  final int shufflesLeft;
  final int undosLeft;
  final bool canUndo;
  final bool locked;
  final VoidCallback onHint;
  final VoidCallback onShuffle;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionChipButton(
            icon: Icons.lightbulb_rounded,
            label: 'Hint',
            count: hintsLeft,
            enabled: !locked && hintsLeft > 0,
            onTap: onHint,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _ActionChipButton(
            icon: Icons.shuffle_rounded,
            label: 'Shuffle',
            count: shufflesLeft,
            enabled: !locked && shufflesLeft > 0,
            onTap: onShuffle,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _ActionChipButton(
            icon: Icons.undo_rounded,
            label: 'Undo',
            count: undosLeft,
            enabled: !locked && canUndo,
            onTap: onUndo,
          ),
        ),
      ],
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final fg = enabled ? c.onCard : c.onLocked;

    return Semantics(
      button: true,
      enabled: enabled,
      label: '$label, $count remaining',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: AppRadius.lgAll,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: enabled ? c.card : c.locked,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: c.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: enabled ? c.primary : c.onLocked),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSm.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: enabled ? c.surface : c.background,
                    borderRadius: AppRadius.fullAll,
                  ),
                  child: Text(
                    '$count',
                    style: AppTextStyles.labelSm.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
