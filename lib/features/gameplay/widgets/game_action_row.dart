import 'package:flutter/material.dart';

import '../../../core/ads/hint_ad_controller.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';

/// Helper action controls (Hint / Rewarded-Ad Refill, Shuffle, Undo).
class GameActionRow extends StatelessWidget {
  const GameActionRow({
    super.key,
    required this.hintsLeft,
    required this.shufflesLeft,
    required this.undosLeft,
    this.storedUndos = 0,
    required this.canUndo,
    this.hasUndoMove,
    required this.locked,
    required this.onHint,
    required this.onShuffle,
    required this.onUndo,
    this.hintVisualState = HintButtonVisualState.hasHints,
    this.justGrantedHints = false,
    this.showAdTooltip = false,
    this.onDismissAdTooltip,
  });

  final int hintsLeft;
  final int shufflesLeft;
  final int undosLeft;
  final int storedUndos;
  final bool canUndo;
  final bool? hasUndoMove;
  final bool locked;
  final VoidCallback onHint;
  final VoidCallback onShuffle;
  final VoidCallback onUndo;
  final HintButtonVisualState hintVisualState;
  final bool justGrantedHints;
  final bool showAdTooltip;
  final VoidCallback? onDismissAdTooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showAdTooltip)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Material(
              color: c.primary.withValues(alpha: 0.12),
              borderRadius: AppRadius.mdAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.smart_display_rounded,
                      size: 16,
                      color: c.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Out of hints? Watch a short ad to get 3 more',
                        style: AppTextStyles.labelSm.copyWith(
                          color: c.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onDismissAdTooltip,
                      borderRadius: AppRadius.fullAll,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(AppIcons.clear, size: 16, color: c.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Row(
          children: [
            Expanded(
              child: _HintActionButton(
                hintsLeft: hintsLeft,
                visualState: hintVisualState,
                justGrantedHints: justGrantedHints,
                locked: locked,
                onTap: onHint,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ActionChipButton(
                icon: AppIcons.shuffle,
                label: shufflesLeft > 0 ? 'Shuffle' : 'Get +2',
                count: shufflesLeft,
                enabled: !locked,
                showGetBadge: shufflesLeft == 0,
                onTap: onShuffle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ActionChipButton(
                icon: AppIcons.undo,
                label: 'Undo',
                count: undosLeft > 0 ? undosLeft : storedUndos,
                enabled:
                    !locked &&
                    (canUndo ||
                        ((hasUndoMove ?? false) &&
                            undosLeft == 0 &&
                            storedUndos > 0)),
                semanticsLabel: undosLeft > 0
                    ? 'Undo last move, $undosLeft remaining'
                    : (storedUndos > 0 && (hasUndoMove ?? false)
                          ? 'Undo last move using 1 stored undo, $storedUndos in bag'
                          : 'Undo unavailable'),
                onTap: onUndo,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HintActionButton extends StatelessWidget {
  const _HintActionButton({
    required this.hintsLeft,
    required this.visualState,
    required this.justGrantedHints,
    required this.locked,
    required this.onTap,
  });

  final int hintsLeft;
  final HintButtonVisualState visualState;
  final bool justGrantedHints;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final hasHints = hintsLeft > 0;
    final visuallyDisabled =
        locked ||
        (!hasHints &&
            (visualState == HintButtonVisualState.refillCapReached ||
                visualState == HintButtonVisualState.adsDisabled));
    final canTap = !locked;
    final fg = visuallyDisabled ? c.onLocked : c.onCard;
    final label = hasHints ? 'Hint' : 'Ad +3';

    final semanticsLabel = hasHints
        ? 'Hint, $hintsLeft remaining'
        : switch (visualState) {
            HintButtonVisualState.hasHints => 'Hint, $hintsLeft remaining',
            HintButtonVisualState.adReady => 'Watch an ad to get 3 more hints',
            HintButtonVisualState.adLoading => 'Loading rewarded ad',
            HintButtonVisualState.offline =>
              'Watch an ad for 3 hints, currently offline',
            HintButtonVisualState.loadFailedRetry =>
              'Retry loading rewarded ad for 3 hints',
            HintButtonVisualState.refillCapReached =>
              'Hint refills used up for this level',
            HintButtonVisualState.adsDisabled =>
              'Hint refills are unavailable right now',
          };

    return Semantics(
      button: true,
      enabled: !visuallyDisabled,
      label: semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: canTap ? onTap : null,
          borderRadius: AppRadius.lgAll,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: visuallyDisabled ? c.locked : c.card,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: c.border),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: justGrantedHints
                  ? Row(
                      key: const ValueKey('granted'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(AppIcons.hint, size: 18, color: c.success),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '+3 hints',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSm.copyWith(
                              color: c.success,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      key: ValueKey('state_${hasHints}_${visualState.name}'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.hint,
                          size: 18,
                          color: visuallyDisabled ? c.onLocked : c.primary,
                        ),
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
                        if (hasHints)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: visuallyDisabled
                                  ? c.background
                                  : c.surface,
                              borderRadius: AppRadius.fullAll,
                            ),
                            child: Text(
                              '$hintsLeft',
                              style: AppTextStyles.labelSm.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                          )
                        else
                          _AdStatusBadge(
                            visualState: visualState,
                            disabled: visuallyDisabled,
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdStatusBadge extends StatelessWidget {
  const _AdStatusBadge({required this.visualState, required this.disabled});

  final HintButtonVisualState visualState;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return switch (visualState) {
      HintButtonVisualState.adLoading => SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(strokeWidth: 2, color: c.primary),
      ),
      HintButtonVisualState.offline => Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.smart_display_rounded, size: 18, color: c.muted),
          Positioned(
            right: -3,
            bottom: -2,
            child: Icon(Icons.wifi_off_rounded, size: 11, color: c.error),
          ),
        ],
      ),
      HintButtonVisualState.refillCapReached ||
      HintButtonVisualState.adsDisabled => Icon(
        Icons.smart_display_rounded,
        size: 18,
        color: c.onLocked,
      ),
      _ => Icon(
        Icons.smart_display_rounded,
        size: 18,
        color: disabled ? c.onLocked : c.primary,
      ),
    };
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.enabled,
    required this.onTap,
    this.showGetBadge = false,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool enabled;
  final VoidCallback onTap;
  final bool showGetBadge;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final fg = enabled ? c.onCard : c.onLocked;

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticsLabel ?? '$label, $count remaining',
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
                if (showGetBadge)
                  Icon(
                    Icons.add_circle_outline_rounded,
                    size: 16,
                    color: enabled ? c.primary : c.onLocked,
                  )
                else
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
