import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';
import '../../../shared/widgets/game_card.dart';

/// Current word preview, potential score, clear button, and Submit CTA.
class WordPreviewBar extends StatelessWidget {
  const WordPreviewBar({
    super.key,
    required this.word,
    required this.potentialScore,
    required this.isValid,
    required this.feedbackMessage,
    required this.onClear,
    required this.onSubmit,
  });

  final String word;
  final int potentialScore;
  final bool isValid;
  final String? feedbackMessage;
  final VoidCallback onClear;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final hasWord = word.isNotEmpty;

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
                Text(
                  feedbackMessage ?? 'YOUR WORD',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSm.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: feedbackMessage != null
                        ? (feedbackMessage!.startsWith('+')
                              ? c.success
                              : c.error)
                        : c.muted,
                  ),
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
                                color: isValid ? c.success : c.onCard,
                                letterSpacing: 1.5,
                                fontSize: 20,
                              )
                            : AppTextStyles.bodyMd.copyWith(color: c.muted),
                      ),
                    ),
                    if (hasWord) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        isValid ? '+$potentialScore' : '—',
                        style: AppTextStyles.bodyMd.copyWith(
                          fontFamily: AppTextStyles.displayFamily,
                          fontWeight: FontWeight.w700,
                          color: isValid ? c.success : c.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (hasWord) ...[
            IconButton(
              onPressed: onClear,
              tooltip: 'Clear selection',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, color: c.muted, size: 20),
            ),
          ],
          const SizedBox(width: AppSpacing.xs),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: isValid ? onSubmit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: isValid ? c.primary : c.locked,
                foregroundColor: isValid ? c.onPrimary : c.onLocked,
                disabledBackgroundColor: c.locked,
                disabledForegroundColor: c.onLocked,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.fullAll,
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
              child: Text(
                'Submit',
                style: AppTextStyles.bodyMd.copyWith(
                  fontFamily: AppTextStyles.displayFamily,
                  fontWeight: FontWeight.w700,
                  color: isValid ? c.onPrimary : c.onLocked,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
