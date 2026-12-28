import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';
import '../../../shared/widgets/modal_container.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/secondary_button.dart';

/// Modal shown when the solver proves the level goal can no longer be reached
/// with the remaining unstruck tiles and moves.
class NoWayForwardModal extends StatelessWidget {
  const NoWayForwardModal({
    super.key,
    required this.canUndo,
    required this.undosLeft,
    this.storedUndos = 0,
    this.hasUndoMove = true,
    required this.onUndo,
    required this.onRestart,
    required this.onLevelSelect,
    this.isDaily = false,
  });

  final bool canUndo;
  final int undosLeft;
  final int storedUndos;
  final bool hasUndoMove;
  final VoidCallback onUndo;
  final VoidCallback onRestart;
  final VoidCallback onLevelSelect;
  final bool isDaily;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return ModalContainer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.secondary.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.route_rounded, color: c.secondary, size: 28),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No Way Forward',
            style: AppTextStyles.headlineLg.copyWith(color: c.onCard),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'The remaining unstruck letters can no longer reach the level goal. Undo your last move or restart to try a different path.',
            style: AppTextStyles.bodyMd.copyWith(color: c.muted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          if (hasUndoMove && (canUndo || storedUndos > 0)) ...[
            PrimaryButton(
              label: canUndo
                  ? 'Undo Last Move ($undosLeft left)'
                  : 'Undo Last Move (Use 1 of $storedUndos Stored)',
              icon: Icons.undo_rounded,
              onPressed: onUndo,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          SecondaryButton(
            label: 'Restart Level',
            icon: Icons.refresh_rounded,
            onPressed: onRestart,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: isDaily ? 'Back to Daily' : 'Level Select',
            icon: isDaily
                ? Icons.calendar_today_rounded
                : Icons.grid_view_rounded,
            onPressed: onLevelSelect,
          ),
        ],
      ),
    );
  }
}
