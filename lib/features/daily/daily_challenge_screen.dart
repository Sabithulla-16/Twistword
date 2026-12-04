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
import '../gameplay/controller/game_assets.dart';
import '../gameplay/engine/rules.dart';
import '../gameplay/models/models.dart';
import '../home/progress_notifier.dart';
import '../rule_intro/rule_intro_modal.dart';
import 'daily_notifier.dart';
import 'daily_puzzle_generator.dart';

/// Daily Challenge screen matching Stitch `11_daily_challenge_light` and
/// TwistWord light/dark theme tokens.
class DailyChallengeScreen extends ConsumerStatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  ConsumerState<DailyChallengeScreen> createState() =>
      _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends ConsumerState<DailyChallengeScreen> {
  Timer? _countdownTimer;
  Duration _remaining = Duration.zero;
  late DateTime _visibleMonth;

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _visibleMonth = DateTime(now.year, now.month, 1);
    _remaining = DailyNotifier.timeUntilMidnight(now);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final cur = ref.read(clockProvider)();
      setState(() => _remaining = DailyNotifier.timeUntilMidnight(cur));
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _onPlayPressed(LevelDef? todayLevel) async {
    ref.read(audioServiceProvider).playSfx(SoundEffect.button);
    if (todayLevel != null && todayLevel.rules.isNotEmpty) {
      final rules = RuleRegistry.fromSpecs(todayLevel.rules);
      final seen = ref.read(progressNotifierProvider).seenRuleIntros;
      final hasUnseen = rules.any((r) => !seen.contains(r.introKey));
      if (hasUnseen) {
        final ok = await showDialog<bool>(
          context: context,
          barrierDismissible: true,
          barrierColor: Colors.transparent,
          builder: (_) => RuleIntroModal(
            level: todayLevel,
            primaryLabel: "GOT IT, LET'S PLAY",
            secondaryLabel: 'Back',
          ),
        );
        if (ok != true || !mounted) return;
        final notifier = ref.read(progressNotifierProvider.notifier);
        for (final r in rules) {
          await notifier.markRuleIntroSeen(r.introKey);
        }
      }
    }
    if (!mounted) return;
    context.push(AppRoutes.dailyGame);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final dailyState = ref.watch(dailyNotifierProvider);
    final assets = ref.watch(gameAssetsProvider);
    final daily = dailyState.daily;
    final effectiveDate = DateTime.parse(dailyState.effectiveDateKey);

    final todayLevel = assets == null
        ? null
        : DailyPuzzleGenerator.levelForDate(
            dailyState.effectiveDateKey,
            assets.dictionary,
          );
    final todayRules = todayLevel == null
        ? const <LevelRule>[]
        : RuleRegistry.fromSpecs(todayLevel.rules);

    final formattedDate =
        '${_weekdayNames[effectiveDate.weekday - 1]}, ${_monthNames[effectiveDate.month - 1].substring(0, 3)} ${effectiveDate.day}';
    final goalSummary = todayLevel == null
        ? 'Complete today\'s word board'
        : switch (todayLevel.goal) {
            ScoreGoal(:final target) => 'Score $target points to complete',
            WordsGoal(:final count) => 'Find $count words to complete',
            CombinedGoal(:final targetScore, :final wordCount) =>
              'Score $targetScore pts & find $wordCount words',
          };

    final (earliestMonth, currentMonth) = _monthBounds(daily, effectiveDate);
    final canPrevMonth = _visibleMonth.isAfter(earliestMonth);
    final canNextMonth = _visibleMonth.isBefore(currentMonth);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Daily Challenge',
              onBack: () => context.go(AppRoutes.home),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: [
                  if (daily.streakEndedNotice) ...[
                    GameCard(
                      backgroundColor: c.surface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: c.secondary,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Streak ended. Complete today\'s puzzle to start a new streak!',
                              style: AppTextStyles.labelSm.copyWith(
                                color: c.onSurface,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => ref
                                .read(dailyNotifierProvider.notifier)
                                .dismissStreakEndedNotice(),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: c.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],

                  // Today's Date Card
                  _TodayCard(
                    formattedDate: formattedDate,
                    todayStatus: dailyState.todayStatus,
                    todayRecord: dailyState.todayRecord,
                    rules: todayRules,
                    goalSummary: goalSummary,
                    clockRollback: dailyState.clockRollback,
                    onPlay: () => _onPlayPressed(todayLevel),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Streak & Countdown Card
                  GameCard(
                    backgroundColor: c.surface,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: c.card,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.local_fire_department_rounded,
                                color: c.primary,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${daily.currentStreak} Day Streak',
                                    style: AppTextStyles.headlineSm.copyWith(
                                      color: c.onSurface,
                                    ),
                                  ),
                                  Text(
                                    'Best streak: ${daily.bestStreak} days',
                                    style: AppTextStyles.labelSm.copyWith(
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: AppRadius.fullAll,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 15,
                                color: c.secondary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Next challenge in ${DailyNotifier.formatCountdown(_remaining)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelSm.copyWith(
                                    color: c.onCard,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Monthly Calendar Card
                  _MonthlyCalendarCard(
                    visibleMonth: _visibleMonth,
                    monthTitle:
                        '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                    effectiveDate: effectiveDate,
                    history: daily.history,
                    canPrev: canPrevMonth,
                    canNext: canNextMonth,
                    onPrev: () => setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month - 1,
                        1,
                      );
                    }),
                    onNext: () => setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month + 1,
                        1,
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Stats Row
                  Row(
                    children: [
                      Expanded(
                        child: _DailyStatCard(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'Completed',
                          value: '${daily.totalCompleted}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _DailyStatCard(
                          icon: Icons.local_fire_department_rounded,
                          label: 'Best Streak',
                          value: '${daily.bestStreak}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _DailyStatCard(
                          icon: Icons.star_outline_rounded,
                          label: 'Best Score',
                          value: '${daily.bestScore}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (DateTime, DateTime) _monthBounds(DailyProgress daily, DateTime effective) {
    final currentMonth = DateTime(effective.year, effective.month, 1);
    var earliest = currentMonth;
    for (final key in daily.history.keys) {
      final dt = DateTime.tryParse(key);
      if (dt != null) {
        final m = DateTime(dt.year, dt.month, 1);
        if (m.isBefore(earliest)) earliest = m;
      }
    }
    return (earliest, currentMonth);
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.formattedDate,
    required this.todayStatus,
    required this.todayRecord,
    required this.rules,
    required this.goalSummary,
    required this.clockRollback,
    required this.onPlay,
  });

  final String formattedDate;
  final DailyTodayStatus todayStatus;
  final DailyDayRecord? todayRecord;
  final List<LevelRule> rules;
  final String goalSummary;
  final bool clockRollback;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return GameCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  formattedDate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSm.copyWith(color: c.onCard),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadius.fullAll,
                ),
                child: Text(
                  'TODAY',
                  style: AppTextStyles.labelSm.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          if (rules.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final r in rules)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: AppRadius.fullAll,
                      border: Border.all(
                        color: c.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      r.title,
                      style: AppTextStyles.labelSm.copyWith(
                        color: c.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            goalSummary,
            style: AppTextStyles.bodyMd.copyWith(color: c.muted),
          ),
          const SizedBox(height: AppSpacing.md),
          if (todayStatus == DailyTodayStatus.completed &&
              todayRecord != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: c.completed,
                borderRadius: AppRadius.lgAll,
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: c.success, size: 28),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Completed Today',
                          style: AppTextStyles.bodyMd.copyWith(
                            color: c.onCompleted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Score: ${todayRecord!.score} · +${todayRecord!.coinsAwarded} Coins',
                          style: AppTextStyles.labelSm.copyWith(
                            color: c.onCompleted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StarRow(stars: todayRecord!.stars, size: 18),
                ],
              ),
            ),
          ] else if (clockRollback) ...[
            Text(
              'Device clock mismatch detected. Restore automatic time to play today\'s challenge.',
              style: AppTextStyles.labelSm.copyWith(color: c.error),
            ),
          ] else ...[
            PrimaryButton(
              label: todayStatus == DailyTodayStatus.inProgress
                  ? 'RESUME'
                  : 'PLAY',
              icon: Icons.play_arrow_rounded,
              onPressed: onPlay,
            ),
          ],
        ],
      ),
    );
  }
}

class _MonthlyCalendarCard extends StatelessWidget {
  const _MonthlyCalendarCard({
    required this.visibleMonth,
    required this.monthTitle,
    required this.effectiveDate,
    required this.history,
    required this.canPrev,
    required this.canNext,
    required this.onPrev,
    required this.onNext,
  });

  final DateTime visibleMonth;
  final String monthTitle;
  final DateTime effectiveDate;
  final Map<String, DailyDayRecord> history;
  final bool canPrev;
  final bool canNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final daysInMonth = DateUtils.getDaysInMonth(
      visibleMonth.year,
      visibleMonth.month,
    );
    // Sunday = 0 .. Saturday = 6
    final firstWeekdayOffset =
        DateTime(visibleMonth.year, visibleMonth.month, 1).weekday % 7;
    final totalCells = firstWeekdayOffset + daysInMonth;
    final rows = (totalCells / 7).ceil();
    final todayDay =
        (effectiveDate.year == visibleMonth.year &&
            effectiveDate.month == visibleMonth.month)
        ? effectiveDate.day
        : -1;

    return GameCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: canPrev ? onPrev : null,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: canPrev ? c.onCard : c.muted.withValues(alpha: 0.4),
                ),
              ),
              Flexible(
                child: Text(
                  monthTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headlineSm.copyWith(
                    color: c.onCard,
                    fontSize: 16,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: canNext ? onNext : null,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: canNext ? c.onCard : c.muted.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              for (final d in const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: AppTextStyles.labelSm.copyWith(
                        color: c.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var r = 0; r < rows; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _buildDayCell(
                        context,
                        r * 7 + col - firstWeekdayOffset + 1,
                        daysInMonth,
                        todayDay,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    int day,
    int daysInMonth,
    int todayDay,
  ) {
    final c = context.twistColors;
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 34);
    }
    final cellDate = DateTime(visibleMonth.year, visibleMonth.month, day);
    final key = DailyPuzzleGenerator.dateKeyFor(cellDate);
    final rec = history[key];
    final isCompleted = rec?.status == DailyDayStatus.completed;
    final isToday = day == todayDay;
    final isPast = cellDate.isBefore(
      DateTime(effectiveDate.year, effectiveDate.month, effectiveDate.day),
    );

    return Container(
      height: 34,
      margin: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: isCompleted
            ? c.completed
            : (isToday
                  ? c.primary.withValues(alpha: 0.14)
                  : Colors.transparent),
        borderRadius: AppRadius.smAll,
        border: isToday ? Border.all(color: c.primary, width: 1.5) : null,
      ),
      alignment: Alignment.center,
      child: isCompleted
          ? Icon(Icons.check_circle_rounded, size: 16, color: c.success)
          : Text(
              '$day',
              style: AppTextStyles.labelSm.copyWith(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                color: isToday
                    ? c.primary
                    : (isPast ? c.muted.withValues(alpha: 0.65) : c.onCard),
              ),
            ),
    );
  }
}

class _DailyStatCard extends StatelessWidget {
  const _DailyStatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return GameCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm + 2,
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: c.primary),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.headlineSm.copyWith(
              color: c.onCard,
              fontSize: 18,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSm.copyWith(color: c.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
