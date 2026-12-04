import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/audio_service.dart';
import '../../core/haptics/haptics_service.dart';
import '../../core/storage/storage_models.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../gameplay/controller/game_assets.dart';
import '../gameplay/engine/level_loader.dart';
import '../gameplay/models/models.dart';
import '../home/progress_notifier.dart';
import '../rule_intro/rule_intro_modal.dart';

/// Lazy sliver 75-level campaign selector grouped into 5 chapters,
/// matching Stitch `04_level_select_light/dark.html`.
class LevelSelectScreen extends ConsumerStatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  ConsumerState<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends ConsumerState<LevelSelectScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _currentLevelKey = GlobalKey();
  int? _shakingLevelId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _currentLevelKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.4,
          duration: AppMotion.normal,
        );
        return;
      }
      if (_scrollController.hasClients) {
        final highest = ref.read(progressNotifierProvider).highestUnlockedLevel;
        final chapterIdx = ((highest - 1) ~/ ChapterInfo.levelsPerChapter);
        final rowInAll = (highest - 1) ~/ 3;
        final approxOffset = (chapterIdx * 130.0 + rowInAll * 112.0 - 160.0)
            .clamp(0.0, _scrollController.position.maxScrollExtent);
        _scrollController.jumpTo(approxOffset);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onLockedTap(int levelId) {
    ref.read(hapticsServiceProvider).light();
    ref.read(audioServiceProvider).playSfx(SoundEffect.invalid);
    setState(() => _shakingLevelId = levelId);
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted && _shakingLevelId == levelId) {
        setState(() => _shakingLevelId = null);
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Complete previous levels to unlock.'),
          duration: Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final progress = ref.watch(progressNotifierProvider);
    final assets = ref.watch(gameAssetsProvider);

    final levels =
        assets?.levels ??
        List.generate(
          ChapterInfo.totalLevels,
          (i) => LevelDef(
            id: i + 1,
            chapter: (i ~/ ChapterInfo.levelsPerChapter) + 1,
            goal: const ScoreGoal(100),
            maxMoves: 8,
            seed: 1000 + (i + 1) * 7919,
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Choose Your Level',
              onBack: () => context.go(AppRoutes.home),
              trailing: [
                StatChip(
                  icon: Icons.star_rounded,
                  value: '${progress.totalStars}',
                  iconColor: c.starEarned,
                ),
              ],
            ),
            Expanded(
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  for (final chapter in ChapterInfo.all)
                    ..._buildChapterSlivers(
                      context: context,
                      chapter: chapter,
                      levels: levels
                          .where((l) => l.chapter == chapter.id)
                          .toList(),
                      progress: progress,
                    ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.xl),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildChapterSlivers({
    required BuildContext context,
    required ChapterInfo chapter,
    required List<LevelDef> levels,
    required PlayerProgress progress,
  }) {
    final c = context.twistColors;
    final chapterUnlocked = progress.highestUnlockedLevel >= chapter.startLevel;
    final completedCount = levels
        .where((l) => progress.levels.containsKey(l.id))
        .length;
    final ratio = levels.isEmpty ? 0.0 : completedCount / levels.length;
    final prevChapterEnd = (chapter.id - 1) * ChapterInfo.levelsPerChapter;

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        sliver: SliverToBoxAdapter(
          child: GameCard(
            backgroundColor: chapterUnlocked ? c.surface : c.locked,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        chapter.title,
                        style: AppTextStyles.headlineSm.copyWith(
                          fontSize: 18,
                          color: chapterUnlocked ? c.onSurface : c.onLocked,
                        ),
                      ),
                    ),
                    if (!chapterUnlocked)
                      Icon(Icons.lock_rounded, size: 18, color: c.onLocked),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  chapterUnlocked
                      ? chapter.description
                      : 'Complete Chapter ${chapter.id - 1} (Level $prevChapterEnd) to unlock',
                  style: AppTextStyles.bodyMd.copyWith(
                    fontSize: 13,
                    color: c.muted,
                  ),
                ),
                if (chapterUnlocked) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Progress',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSm.copyWith(color: c.muted),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '$completedCount / ${levels.length} Completed',
                        style: AppTextStyles.labelSm.copyWith(
                          color: c.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GameProgressBar(value: ratio, height: 8),
                ],
              ],
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.96,
          ),
          delegate: SliverChildBuilderDelegate((context, i) {
            final level = levels[i];
            final lp = progress.levels[level.id];
            final isCompleted = lp != null;
            final isCurrent = level.id == progress.highestUnlockedLevel;
            final isLocked = level.id > progress.highestUnlockedLevel;

            return _LevelGridTile(
              key: isCurrent ? _currentLevelKey : ValueKey('level_${level.id}'),
              level: level,
              stars: lp?.stars ?? 0,
              isCompleted: isCompleted,
              isCurrent: isCurrent,
              isLocked: isLocked,
              isBoss: ChapterInfo.isBossLevel(level.id),
              isShaking: _shakingLevelId == level.id,
              onTap: () {
                if (isLocked) {
                  _onLockedTap(level.id);
                } else {
                  ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                  launchLevelWithRuleIntro(context, ref, level);
                }
              },
            );
          }, childCount: levels.length),
        ),
      ),
    ];
  }
}

class _LevelGridTile extends StatelessWidget {
  const _LevelGridTile({
    super.key,
    required this.level,
    required this.stars,
    required this.isCompleted,
    required this.isCurrent,
    required this.isLocked,
    required this.isBoss,
    required this.isShaking,
    required this.onTap,
  });

  final LevelDef level;
  final int stars;
  final bool isCompleted;
  final bool isCurrent;
  final bool isLocked;
  final bool isBoss;
  final bool isShaking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final brightness = Theme.of(context).brightness;

    final Color bg;
    final Color fg;
    if (isLocked) {
      bg = c.locked;
      fg = c.onLocked;
    } else if (isCurrent && !isCompleted) {
      bg = c.primary;
      fg = c.onPrimary;
    } else if (isCompleted) {
      bg = c.completed;
      fg = c.onCompleted;
    } else {
      bg = c.card;
      fg = c.onCard;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: isShaking ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 280),
      builder: (context, t, child) {
        final dx = isShaking ? (t < 0.5 ? -5.0 : 5.0) * (1.0 - t) : 0.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Semantics(
        button: true,
        enabled: !isLocked,
        label:
            'Level ${level.id}'
            '${isBoss ? ', boss level' : ''}'
            '${isLocked ? ', locked' : ''}'
            '${isCompleted ? ', $stars stars' : ''}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.lgAll,
            child: Container(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: isCurrent
                      ? c.primary
                      : (isBoss ? c.secondary : c.border),
                  width: (isCurrent || isBoss) ? 2 : 1,
                ),
                boxShadow: isLocked ? const [] : AppShadows.card(brightness),
              ),
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Stack(
                children: [
                  if (isBoss)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Icon(
                        Icons.workspace_premium_rounded,
                        size: 16,
                        color: isCurrent ? fg : c.secondary,
                      ),
                    ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          level.id.toString().padLeft(2, '0'),
                          style: AppTextStyles.headlineSm.copyWith(
                            color: fg,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (isLocked)
                          Icon(Icons.lock_rounded, size: 18, color: fg)
                        else if (isCompleted)
                          StarRow(stars: stars, size: 15, spacing: 2)
                        else if (isCurrent)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.onPrimary.withValues(alpha: 0.2),
                              borderRadius: AppRadius.fullAll,
                            ),
                            child: Text(
                              'PLAY',
                              style: AppTextStyles.labelSm.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                              ),
                            ),
                          )
                        else
                          const StarRow(stars: 0, size: 15, spacing: 2),
                      ],
                    ),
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
