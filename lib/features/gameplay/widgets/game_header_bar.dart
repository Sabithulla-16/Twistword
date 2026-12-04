import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../engine/rules.dart';
import '../models/models.dart';

/// Top header, rule banner, and score/goal progress bar for the Game Screen.
class GameHeaderBar extends StatelessWidget {
  const GameHeaderBar({
    super.key,
    required this.level,
    required this.rules,
    required this.score,
    required this.movesLeft,
    required this.foundWordsCount,
    required this.foundQualifyingWordsCount,
    required this.starsPreview,
    required this.onPause,
    required this.onRuleInfo,
    this.isDaily = false,
    this.dailyDateKey,
  });

  final LevelDef level;
  final RuleSet rules;
  final int score;
  final int movesLeft;
  final int foundWordsCount;
  final int foundQualifyingWordsCount;
  final int starsPreview;
  final VoidCallback onPause;
  final VoidCallback onRuleInfo;
  final bool isDaily;
  final String? dailyDateKey;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final lowMoves = movesLeft <= 2;

    final (
      String goalLeftText,
      String goalRightText,
      double progressRatio,
    ) = switch (level.goal) {
      ScoreGoal(:final target) => (
        '$score pts',
        'Target: $target',
        target <= 0 ? 1.0 : score / target,
      ),
      WordsGoal(:final count, :final minLength) => (
        '$foundQualifyingWordsCount / $count words',
        minLength > 3 ? '$minLength+ letters' : 'Goal: $count words',
        count <= 0 ? 1.0 : foundQualifyingWordsCount / count,
      ),
      CombinedGoal(:final targetScore, :final wordCount) => (
        '$score/$targetScore pts · $foundWordsCount/$wordCount words',
        'Combined',
        ((score / targetScore).clamp(0.0, 1.0) +
                (foundWordsCount / wordCount).clamp(0.0, 1.0)) /
            2.0,
      ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top bar: Pause | Level | Stars
        Row(
          children: [
            Semantics(
              button: true,
              label: 'Pause game',
              child: InkWell(
                onTap: onPause,
                borderRadius: AppRadius.mdAll,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(color: c.border),
                  ),
                  child: Icon(
                    Icons.pause_rounded,
                    color: c.onBackground,
                    size: 22,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: isDaily
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Daily Challenge',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineSm.copyWith(
                              color: c.onBackground,
                              fontSize: 16,
                            ),
                          ),
                          if (dailyDateKey != null && dailyDateKey!.isNotEmpty)
                            Text(
                              _formatDailyDate(dailyDateKey!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSm.copyWith(
                                color: c.muted,
                              ),
                            ),
                        ],
                      )
                    : Text(
                        'LEVEL ${level.id.toString().padLeft(2, '0')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headlineSm.copyWith(
                          color: c.onBackground,
                          fontSize: 18,
                        ),
                      ),
              ),
            ),
            StarRow(stars: starsPreview, size: 20, spacing: 2),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),

        // Rule Banner (if level has rules)
        if (rules.rules.isNotEmpty) ...[
          InkWell(
            onTap: onRuleInfo,
            borderRadius: AppRadius.mdAll,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: c.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.block_rounded, size: 16, color: c.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 46),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        clipBehavior: Clip.hardEdge,
                        children: [
                          for (final r in rules.rules)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: c.card,
                                borderRadius: AppRadius.fullAll,
                                border: Border.all(
                                  color: c.primary.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Text(
                                r.title,
                                style: AppTextStyles.labelSm.copyWith(
                                  fontSize: 11,
                                  color: c.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Icon(Icons.info_outline_rounded, size: 18, color: c.muted),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],

        // Score + Goal + Moves
        GameCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          borderRadius: AppRadius.lgAll,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      goalLeftText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontFamily: AppTextStyles.displayFamily,
                        fontWeight: FontWeight.w700,
                        color: c.onCard,
                      ),
                    ),
                  ),
                  Text(
                    goalRightText,
                    style: AppTextStyles.labelSm.copyWith(color: c.muted),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: lowMoves
                          ? c.error.withValues(alpha: 0.16)
                          : c.surface,
                      borderRadius: AppRadius.fullAll,
                    ),
                    child: Text(
                      '$movesLeft MOVES LEFT',
                      style: AppTextStyles.labelSm.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: lowMoves ? c.error : c.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              GameProgressBar(
                value: progressRatio,
                height: 8,
                fillColor: progressRatio >= 1.0 ? c.success : c.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _formatDailyDate(String dateKey) {
    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null) return dateKey;
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[parsed.weekday - 1]}, ${parsed.day} ${months[parsed.month - 1]}';
  }
}
