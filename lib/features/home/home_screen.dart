import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/audio_service.dart';
import '../../core/storage/storage_models.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../daily/daily_notifier.dart';
import '../gameplay/controller/game_assets.dart';
import '../gameplay/engine/board_generator.dart';
import '../gameplay/models/models.dart';
import '../rule_intro/rule_intro_modal.dart';
import 'progress_notifier.dart';

/// Main Home / Menu screen matching Stitch `03_home_light/dark.html`.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.twistColors;
    final progress = ref.watch(progressNotifierProvider);
    final assets = ref.watch(gameAssetsProvider);
    final activeSave = ref.read(gameSaveRepositoryProvider).loadActiveSave();

    final targetLevelId = activeSave?.levelId ?? progress.highestUnlockedLevel;
    final levelDef = assets?.levelById(targetLevelId);
    final levelProg = progress.levels[targetLevelId];

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header
              Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: AppRadius.smAll,
                          child: Image.asset(
                            'assets/images/home_logo.webp',
                            width: 32,
                            height: 32,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'TwistWord',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headlineSm.copyWith(
                              color: c.accent,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  StatChip(
                    icon: Icons.star_rounded,
                    value: '${progress.totalStars}',
                    iconColor: c.starEarned,
                    semanticsLabel: '${progress.totalStars} stars',
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  StatChip(
                    icon: Icons.monetization_on_rounded,
                    value: '${progress.coins}',
                    iconColor: c.secondary,
                    semanticsLabel: '${progress.coins} coins, open store',
                    onTap: () {
                      ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                      context.go(AppRoutes.store);
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // 2. Welcome section
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ready for a twist?',
                          style: AppTextStyles.headlineMd.copyWith(
                            color: c.onBackground,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Your next word challenge awaits.',
                          style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: 84,
                    height: 64,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          child: Transform.rotate(
                            angle: -0.175,
                            child: const LetterTile(letter: 'T', size: 32),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 0,
                          child: Transform.rotate(
                            angle: 0.14,
                            child: const LetterTile(
                              letter: 'W',
                              size: 32,
                              status: LetterTileStatus.warning,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 24,
                          child: Transform.rotate(
                            angle: -0.07,
                            child: const LetterTile(letter: 'I', size: 32),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // 3. Continue Playing Card
              _ContinuePlayingCard(
                levelId: targetLevelId,
                levelDef: levelDef,
                levelProgress: levelProg,
                activeSave: activeSave,
                assets: assets,
                onPlay: () {
                  ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                  if (levelDef != null) {
                    launchLevelWithRuleIntro(
                      context,
                      ref,
                      levelDef,
                      isResuming:
                          activeSave != null &&
                          activeSave.levelId == targetLevelId,
                    );
                  } else {
                    context.push(AppRoutes.gameLevel(targetLevelId));
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // 4. Daily Challenge Card
              _HomeDailyCard(
                onTap: () {
                  ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                  context.go(AppRoutes.daily);
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // 5. Quick Access: Word Collection
              GameCard(
                onTap: () {
                  ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                  context.go(AppRoutes.collection);
                },
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: c.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Word Collection',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMd.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.onCard,
                            ),
                          ),
                          Text(
                            '${progress.wordCollection.length} words discovered · ${progress.stats.levelsCompleted} / ${GameConfig.totalLevels} levels',
                            style: AppTextStyles.labelSm.copyWith(
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: c.muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeDailyCard extends ConsumerStatefulWidget {
  const _HomeDailyCard({required this.onTap});

  final VoidCallback onTap;

  @override
  ConsumerState<_HomeDailyCard> createState() => _HomeDailyCardState();
}

class _HomeDailyCardState extends ConsumerState<_HomeDailyCard> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _syncRemaining();
    });
  }

  void _syncRemaining() {
    final now = ref.read(clockProvider)();
    final next = DailyNotifier.timeUntilMidnight(now);
    if (next != _remaining) {
      if (mounted) {
        setState(() => _remaining = next);
      } else {
        _remaining = next;
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final dailyState = ref.watch(dailyNotifierProvider);
    final countdown = DailyNotifier.formatCountdown(_remaining);

    final (
      String statusLabel,
      Color badgeBg,
      Color badgeFg,
    ) = switch (dailyState.todayStatus) {
      DailyTodayStatus.completed => ('Completed', c.completed, c.onCompleted),
      DailyTodayStatus.inProgress => (
        'Resume',
        c.secondary.withValues(alpha: 0.22),
        c.onSurface,
      ),
      DailyTodayStatus.notStarted => ('Play', c.primary, c.onPrimary),
    };

    final subtitle = switch (dailyState.todayStatus) {
      DailyTodayStatus.completed => 'Next challenge in $countdown',
      DailyTodayStatus.inProgress => 'Game in progress · tap to resume',
      DailyTodayStatus.notStarted => 'Fresh puzzle ready · $countdown left',
    };

    return GameCard(
      onTap: widget.onTap,
      backgroundColor: c.surface,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: AppRadius.mdAll,
            ),
            child: Icon(
              dailyState.todayStatus == DailyTodayStatus.completed
                  ? Icons.check_circle_rounded
                  : Icons.calendar_today_rounded,
              color: dailyState.todayStatus == DailyTodayStatus.completed
                  ? c.success
                  : c.secondary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Daily Challenge',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w700,
                          color: c.onSurface,
                        ),
                      ),
                    ),
                    if (dailyState.daily.currentStreak > 0) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 15,
                        color: c.primary,
                      ),
                      Text(
                        '${dailyState.daily.currentStreak}',
                        style: AppTextStyles.labelSm.copyWith(
                          color: c.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSm.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: AppRadius.fullAll,
            ),
            child: Text(
              statusLabel,
              style: AppTextStyles.labelSm.copyWith(
                color: badgeFg,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinuePlayingCard extends StatelessWidget {
  const _ContinuePlayingCard({
    required this.levelId,
    required this.levelDef,
    required this.levelProgress,
    required this.activeSave,
    required this.assets,
    required this.onPlay,
  });

  final int levelId;
  final LevelDef? levelDef;
  final LevelProgress? levelProgress;
  final ActiveGameSave? activeSave;
  final GameAssets? assets;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final hasResume = activeSave != null && activeSave!.levelId == levelId;

    String subtitle;
    if (hasResume) {
      final snapScore = (activeSave!.snapshot['score'] as num?)?.toInt() ?? 0;
      final snapMoves =
          (activeSave!.snapshot['movesLeft'] as num?)?.toInt() ?? 0;
      subtitle = '$snapScore pts · $snapMoves moves left';
    } else if (levelDef != null) {
      subtitle = switch (levelDef!.goal) {
        ScoreGoal(:final target) => 'Goal: $target points',
        WordsGoal(:final count) => 'Goal: $count words',
        CombinedGoal(:final targetScore, :final wordCount) =>
          'Goal: $targetScore pts & $wordCount words',
      };
    } else {
      subtitle = 'Ready to play';
    }

    final previewLetters = _buildPreviewLetters();

    return GameCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  'Level ${levelId.toString().padLeft(2, '0')}',
                  style: AppTextStyles.labelSm.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StarRow(stars: levelProgress?.stars ?? 0, size: 20),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasResume ? 'Continue Playing' : 'Next Challenge',
                      style: AppTextStyles.headlineSm.copyWith(color: c.onCard),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              _MiniBoardPreview(letters: previewLetters),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: 'PLAY NOW',
            icon: Icons.play_arrow_rounded,
            onPressed: onPlay,
          ),
        ],
      ),
    );
  }

  List<List<String>> _buildPreviewLetters() {
    if (activeSave != null && activeSave!.levelId == levelId) {
      try {
        final snap = GameSnapshot.fromJson(activeSave!.snapshot);
        return [
          for (var r = 0; r < 4; r++)
            [for (var c = 0; c < 4; c++) snap.board.cells[r][c]?.letter ?? 'A'],
        ];
      } catch (_) {
        // Fall back to deterministic level board below.
      }
    }
    if (assets != null && levelDef != null) {
      final board = BoardGenerator.generate(
        levelDef!,
        assets!.dictionary,
      ).board;
      return [
        for (var r = 0; r < 4; r++)
          [for (var c = 0; c < 4; c++) board.cells[r][c]?.letter ?? 'A'],
      ];
    }
    return const [
      ['S', 'T', 'A', 'R'],
      ['W', 'O', 'R', 'D'],
      ['P', 'L', 'A', 'Y'],
      ['G', 'A', 'M', 'E'],
    ];
  }
}

class _MiniBoardPreview extends StatelessWidget {
  const _MiniBoardPreview({required this.letters});

  final List<List<String>> letters;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < letters.length; r++)
            Padding(
              padding: EdgeInsets.only(bottom: r < letters.length - 1 ? 3 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < letters[r].length; col++)
                    Padding(
                      padding: EdgeInsets.only(
                        right: col < letters[r].length - 1 ? 3 : 0,
                      ),
                      child: LetterTile(letter: letters[r][col], size: 20),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
