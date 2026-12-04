import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/audio_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../../core/storage/storage_providers.dart';
import '../daily/daily_notifier.dart';
import '../gameplay/controller/game_assets.dart';
import '../gameplay/controller/game_controller.dart';
import '../gameplay/models/models.dart';
import '../home/progress_notifier.dart';
import '../rule_intro/rule_intro_modal.dart';

/// Level Complete screen matching Stitch `08_level_complete_light/dark.html`.
class LevelCompleteScreen extends ConsumerStatefulWidget {
  const LevelCompleteScreen({super.key, this.isDaily = false});

  final bool isDaily;

  @override
  ConsumerState<LevelCompleteScreen> createState() =>
      _LevelCompleteScreenState();
}

class _LevelCompleteScreenState extends ConsumerState<LevelCompleteScreen> {
  bool _persisted = false;
  int _coinsAwarded = 0;
  int _newStreak = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _persistOnce());
  }

  Future<void> _persistOnce() async {
    if (_persisted || !mounted) return;
    _persisted = true;
    final state = ref.read(gameControllerProvider);
    final level = state.level;
    if (level == null) return;

    if (widget.isDaily || state.isDaily) {
      final dateKey =
          state.dailyDateKey ??
          ref.read(dailyNotifierProvider).effectiveDateKey;
      final res = await ref
          .read(dailyNotifierProvider.notifier)
          .recordCompletion(
            dateKey: dateKey,
            stars: state.starsPreview,
            score: state.score,
            movesUsed: state.movesUsed,
            newWords: state.foundWords,
            bestWord: state.bestWord,
            bestWordScore: state.bestWordScore,
          );
      if (mounted) {
        setState(() {
          _coinsAwarded = res.coinsAwarded;
          _newStreak = res.newStreak;
        });
      }
      return;
    }

    final coins = await ref
        .read(progressNotifierProvider.notifier)
        .recordLevelCompletion(
          levelId: level.id,
          starsEarned: state.starsPreview,
          score: state.score,
          newWords: state.foundWords,
          bestWord: state.bestWord,
          bestWordScore: state.bestWordScore,
        );
    if (mounted) {
      setState(() => _coinsAwarded = coins);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final state = ref.watch(gameControllerProvider);
    final assets = ref.watch(gameAssetsProvider);
    final level = state.level;

    if (level == null) {
      return Scaffold(
        body: Center(
          child: PrimaryButton(
            label: 'LEVEL SELECT',
            expand: false,
            onPressed: () => context.go(AppRoutes.levels),
          ),
        ),
      );
    }

    final targetSummary = switch (level.goal) {
      ScoreGoal(:final target) => 'Target: $target',
      WordsGoal(:final count) => 'Target: $count words',
      CombinedGoal(:final targetScore, :final wordCount) =>
        'Target: $targetScore pts & $wordCount words',
    };
    final isDailyMode = widget.isDaily || state.isDaily;
    final hasNext = !isDailyMode && level.id < 75;
    final now = ref.watch(clockProvider)();
    final nextCountdown = DailyNotifier.formatCountdown(
      DailyNotifier.timeUntilMidnight(now),
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadius.fullAll,
                ),
                child: Text(
                  isDailyMode
                      ? 'DAILY · ${state.dailyDateKey ?? ''}'
                      : 'LEVEL ${level.id.toString().padLeft(2, '0')}',
                  style: AppTextStyles.labelSm.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Level Complete!',
                textAlign: TextAlign.center,
                style: AppTextStyles.headlineLg.copyWith(color: c.onBackground),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Amazing! You cracked the twist.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMd.copyWith(color: c.muted),
              ),
              const SizedBox(height: AppSpacing.lg),

              StarRow(stars: state.starsPreview, size: 46, spacing: 8),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                children: [
                  StatChip(
                    icon: Icons.auto_awesome_rounded,
                    value: '+${state.starsPreview} Stars Earned',
                    iconColor: c.starEarned,
                  ),
                  if (_coinsAwarded > 0)
                    StatChip(
                      icon: Icons.monetization_on_rounded,
                      value: '+$_coinsAwarded Coins',
                      iconColor: c.secondary,
                    ),
                  if (isDailyMode && _newStreak > 0)
                    StatChip(
                      icon: Icons.local_fire_department_rounded,
                      value: '$_newStreak Day Streak',
                      iconColor: c.primary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Score summary card
              GameCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Text(
                      'FINAL SCORE',
                      style: AppTextStyles.labelSm.copyWith(
                        color: c.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.score}',
                      style: AppTextStyles.displayLg.copyWith(
                        color: c.primary,
                        fontSize: 44,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: c.success,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          targetSummary,
                          style: AppTextStyles.labelSm.copyWith(
                            color: c.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    _SummaryRow(
                      label: 'Words Found',
                      value: '${state.foundWords.length}',
                    ),
                    const SizedBox(height: 6),
                    _SummaryRow(
                      label: 'Moves Used',
                      value: '${state.movesUsed} (${state.movesLeft} left)',
                    ),
                    if (state.star3MaxMoves > 0) ...[
                      const SizedBox(height: 6),
                      _SummaryRow(
                        label: 'Star Thresholds',
                        value:
                            '3-star <= ${state.star3MaxMoves} · 2-star <= ${state.star2MaxMoves}',
                      ),
                    ],
                    if (state.bestWord.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      _SummaryRow(
                        label: 'Best Word',
                        value: '${state.bestWord} (+${state.bestWordScore})',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (isDailyMode) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: GameCard(
                    backgroundColor: c.surface,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: c.secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Next challenge in $nextCountdown',
                          style: AppTextStyles.labelSm.copyWith(
                            color: c.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PrimaryButton(
                  label: 'BACK TO DAILY',
                  icon: Icons.calendar_today_rounded,
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                    context.go(AppRoutes.daily);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: 'HOME',
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                    context.go(AppRoutes.home);
                  },
                ),
              ] else ...[
                if (!hasNext)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: GameCard(
                      backgroundColor: c.completed,
                      child: Row(
                        children: [
                          Icon(Icons.emoji_events_rounded, color: c.starEarned),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'All 75 levels complete! You mastered every twist.',
                              style: AppTextStyles.bodyMd.copyWith(
                                color: c.onCompleted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (hasNext) ...[
                  PrimaryButton(
                    label: 'NEXT LEVEL',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      ref
                          .read(audioServiceProvider)
                          .playSfx(SoundEffect.button);
                      final nextId = level.id + 1;
                      final nextLevel = assets?.levelById(nextId);
                      if (nextLevel != null) {
                        launchLevelWithRuleIntro(
                          context,
                          ref,
                          nextLevel,
                          replace: true,
                        );
                      } else {
                        context.go(AppRoutes.gameLevel(nextId));
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                SecondaryButton(
                  label: 'REPLAY LEVEL',
                  icon: Icons.refresh_rounded,
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                    context.go(AppRoutes.gameLevel(level.id));
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: 'LEVEL SELECT',
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                    context.go(AppRoutes.levels);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyMd.copyWith(color: c.muted)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTextStyles.bodyMd.copyWith(
              color: c.onCard,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
