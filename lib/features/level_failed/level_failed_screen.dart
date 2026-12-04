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
import '../daily/daily_notifier.dart';
import '../gameplay/controller/game_controller.dart';
import '../gameplay/models/models.dart';

/// Encouraging Level Failed screen matching Stitch `09_level_failed_light/dark.html`.
class LevelFailedScreen extends ConsumerStatefulWidget {
  const LevelFailedScreen({super.key, this.isDaily = false});

  final bool isDaily;

  @override
  ConsumerState<LevelFailedScreen> createState() => _LevelFailedScreenState();
}

class _LevelFailedScreenState extends ConsumerState<LevelFailedScreen> {
  bool _recorded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_recorded || !mounted) return;
      _recorded = true;
      final st = ref.read(gameControllerProvider);
      if (widget.isDaily || st.isDaily) {
        final dateKey =
            st.dailyDateKey ?? ref.read(dailyNotifierProvider).effectiveDateKey;
        ref
            .read(dailyNotifierProvider.notifier)
            .recordFailure(
              dateKey: dateKey,
              score: st.score,
              movesUsed: st.movesUsed,
            );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final state = ref.watch(gameControllerProvider);
    final level = state.level;
    final isDailyMode = widget.isDaily || state.isDaily;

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

    final (
      double ratio,
      String progressText,
      String targetLabel,
    ) = switch (level.goal) {
      ScoreGoal(:final target) => (
        target <= 0 ? 0.0 : (state.score / target).clamp(0.0, 1.0),
        '${state.score} / $target POINTS',
        '$target pts',
      ),
      WordsGoal(:final count) => (
        count <= 0 ? 0.0 : (state.foundWords.length / count).clamp(0.0, 1.0),
        '${state.foundWords.length} / $count WORDS',
        '$count words',
      ),
      CombinedGoal(:final targetScore, :final wordCount) => (
        (((state.score / targetScore).clamp(0.0, 1.0)) +
                ((state.foundWords.length / wordCount).clamp(0.0, 1.0))) /
            2.0,
        '${state.score}/$targetScore PTS · ${state.foundWords.length}/$wordCount WORDS',
        '$targetScore pts & $wordCount words',
      ),
    };

    final pct = (ratio * 100).round();
    final movesUsed = level.maxMoves - state.movesLeft;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LetterTile(letter: 'W', size: 38),
                  SizedBox(width: 6),
                  LetterTile(
                    letter: 'O',
                    size: 38,
                    status: LetterTileStatus.selected,
                  ),
                  SizedBox(width: 6),
                  LetterTile(letter: 'R', size: 38),
                  SizedBox(width: 6),
                  LetterTile(letter: 'D', size: 38),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Almost There!',
                textAlign: TextAlign.center,
                style: AppTextStyles.headlineLg.copyWith(color: c.onBackground),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                "Don't give up! Every attempt makes you smarter.",
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMd.copyWith(color: c.muted),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Incomplete progress card
              GameCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$pct%',
                          style: AppTextStyles.headlineSm.copyWith(
                            color: c.primary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: c.error.withValues(alpha: 0.14),
                            borderRadius: AppRadius.fullAll,
                          ),
                          child: Text(
                            'TARGET NOT REACHED',
                            style: AppTextStyles.labelSm.copyWith(
                              color: c.error,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GameProgressBar(
                      value: ratio,
                      height: 10,
                      fillColor: c.secondary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      progressText,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.onCard,
                      ),
                    ),
                    Text(
                      isDailyMode
                          ? 'Out of moves on Daily Challenge'
                          : 'Out of moves on Level ${level.id.toString().padLeft(2, '0')}',
                      style: AppTextStyles.labelSm.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Performance summary
              GameCard(
                child: Column(
                  children: [
                    _StatRow(label: 'Final Score', value: '${state.score}'),
                    const SizedBox(height: 6),
                    _StatRow(label: 'Target', value: targetLabel),
                    const SizedBox(height: 6),
                    _StatRow(
                      label: 'Words Found',
                      value: '${state.foundWords.length}',
                    ),
                    const SizedBox(height: 6),
                    _StatRow(label: 'Moves Used', value: '$movesUsed'),
                    const SizedBox(height: 6),
                    const _StatRow(label: 'Stars Earned', value: '0 / 3'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Strategy tip
              GameCard(
                backgroundColor: c.surface,
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_rounded, color: c.secondary, size: 28),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Try a different strategy!',
                            style: AppTextStyles.bodyMd.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _tipForLevel(level),
                            style: AppTextStyles.labelSm.copyWith(
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (isDailyMode) ...[
                PrimaryButton(
                  label: 'TRY AGAIN',
                  icon: Icons.refresh_rounded,
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                    context.go(AppRoutes.dailyGame);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: 'BACK TO DAILY',
                  icon: Icons.calendar_today_rounded,
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                    context.go(AppRoutes.daily);
                  },
                ),
              ] else ...[
                PrimaryButton(
                  label: 'TRY AGAIN',
                  icon: Icons.refresh_rounded,
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                    context.go(AppRoutes.gameLevel(level.id));
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(
                  label: 'GET A HINT',
                  icon: Icons.lightbulb_rounded,
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                    context.go('${AppRoutes.gameLevel(level.id)}?hint=1');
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

  String _tipForLevel(LevelDef level) {
    if (level.rules.any((r) => r.id == 'downward_only')) {
      return 'Start near the top row so you have room to chain longer downward words.';
    }
    if (level.rules.any((r) => r.id == 'no_diagonal')) {
      return 'Look for L-shaped and zig-zag horizontal/vertical paths.';
    }
    return 'Look for longer words and make every move count.';
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyMd.copyWith(color: c.muted)),
        Text(
          value,
          style: AppTextStyles.bodyMd.copyWith(
            color: c.onCard,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
