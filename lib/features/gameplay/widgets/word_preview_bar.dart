import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';
import '../../../shared/widgets/game_card.dart';
import '../engine/word_validity.dart';

/// Current word preview, live validity indicator, clear button, and Submit CTA.
class WordPreviewBar extends StatelessWidget {
  const WordPreviewBar({
    super.key,
    required this.word,
    required this.potentialScore,
    required this.isValid,
    required this.feedbackMessage,
    required this.onClear,
    required this.onSubmit,
    this.validityStatus = WordValidityStatus.empty,
    this.violatedRuleTitle,
  });

  final String word;
  final int potentialScore;
  final bool isValid;
  final String? feedbackMessage;
  final VoidCallback onClear;
  final VoidCallback onSubmit;
  final WordValidityStatus validityStatus;
  final String? violatedRuleTitle;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final hasWord = word.isNotEmpty;
    final effectiveStatus =
        hasWord && validityStatus == WordValidityStatus.empty
        ? (isValid ? WordValidityStatus.valid : WordValidityStatus.neutral)
        : validityStatus;
    final submitEnabled =
        hasWord && (effectiveStatus == WordValidityStatus.valid || isValid);

    final (
      IconData? statusIcon,
      Color statusColor,
      String statusText,
    ) = switch (effectiveStatus) {
      WordValidityStatus.valid => (
        Icons.check_circle_rounded,
        c.success,
        'Valid word +$potentialScore',
      ),
      WordValidityStatus.alreadyFound => (
        Icons.info_outline_rounded,
        c.secondary,
        'Already found',
      ),
      WordValidityStatus.ruleBroken => (
        Icons.block_rounded,
        c.error,
        'Breaks the rule: ${violatedRuleTitle ?? 'Twist'}',
      ),
      WordValidityStatus.deadEnd => (
        Icons.undo_rounded,
        c.error,
        'No word starts with this · Tap last tile to undo',
      ),
      WordValidityStatus.tooShort => (
        Icons.more_horiz_rounded,
        c.muted,
        'Minimum 3 letters',
      ),
      WordValidityStatus.neutral => (
        Icons.trending_flat_rounded,
        c.muted,
        'Keep going…',
      ),
      WordValidityStatus.empty => (
        null,
        feedbackMessage != null
            ? (feedbackMessage!.startsWith('+') ? c.success : c.error)
            : c.muted,
        feedbackMessage ?? 'YOUR WORD',
      ),
    };

    final wordColor = switch (effectiveStatus) {
      WordValidityStatus.valid => c.success,
      WordValidityStatus.alreadyFound => c.secondary,
      WordValidityStatus.ruleBroken || WordValidityStatus.deadEnd => c.error,
      _ => c.onCard,
    };

    return GameCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      borderRadius: AppRadius.lgAll,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (statusIcon != null) ...[
                      Icon(statusIcon, size: 13, color: statusColor),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSm.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        hasWord ? word : 'Tap or drag letters',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hasWord
                            ? AppTextStyles.headlineSm.copyWith(
                                color: wordColor,
                                letterSpacing: 1.5,
                                fontSize: 20,
                              )
                            : AppTextStyles.bodyMd.copyWith(color: c.muted),
                      ),
                    ),
                    if (hasWord) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        submitEnabled ? '+$potentialScore' : '—',
                        style: AppTextStyles.bodyMd.copyWith(
                          fontFamily: AppTextStyles.displayFamily,
                          fontWeight: FontWeight.w700,
                          color: submitEnabled ? c.success : c.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (hasWord) ...[
            Semantics(
              button: true,
              label: 'Clear selected word $word',
              child: IconButton(
                onPressed: onClear,
                tooltip: 'Clear selection',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, color: c.muted, size: 20),
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            button: true,
            enabled: submitEnabled,
            label: submitEnabled
                ? 'Submit word $word for $potentialScore points'
                : 'Submit word unavailable',
            child: SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: submitEnabled ? onSubmit : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: submitEnabled ? c.primary : c.locked,
                  foregroundColor: submitEnabled ? c.onPrimary : c.onLocked,
                  disabledBackgroundColor: c.locked,
                  disabledForegroundColor: c.onLocked,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.fullAll,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                ),
                child: Text(
                  'Submit',
                  style: AppTextStyles.bodyMd.copyWith(
                    fontFamily: AppTextStyles.displayFamily,
                    fontWeight: FontWeight.w700,
                    color: submitEnabled ? c.onPrimary : c.onLocked,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
