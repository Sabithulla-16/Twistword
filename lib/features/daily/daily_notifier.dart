import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/daily_repository.dart';
import '../../core/storage/storage_models.dart';
import '../../core/storage/storage_providers.dart';
import '../home/progress_notifier.dart';
import 'daily_puzzle_generator.dart';

enum DailyTodayStatus { notStarted, inProgress, completed }

class DailyState extends Equatable {
  const DailyState({
    required this.effectiveDateKey,
    required this.daily,
    this.hasActiveSave = false,
    this.clockRollback = false,
  });

  final String effectiveDateKey;
  final DailyProgress daily;
  final bool hasActiveSave;
  final bool clockRollback;

  DailyDayRecord? get todayRecord => daily.history[effectiveDateKey];

  DailyTodayStatus get todayStatus {
    final rec = todayRecord;
    if (rec != null && rec.status == DailyDayStatus.completed) {
      return DailyTodayStatus.completed;
    }
    if (hasActiveSave) return DailyTodayStatus.inProgress;
    return DailyTodayStatus.notStarted;
  }

  @override
  List<Object?> get props => [
    effectiveDateKey,
    daily,
    hasActiveSave,
    clockRollback,
  ];
}

/// Reactive Riverpod notifier for Daily Challenge state, streaks, and midnight rollover.
class DailyNotifier extends Notifier<DailyState> {
  late DailyRepository _repo;
  late DateTime Function() _now;
  Timer? _midnightTimer;

  @override
  DailyState build() {
    _repo = ref.watch(dailyRepositoryProvider);
    _now = ref.watch(clockProvider);
    ref.onDispose(() => _midnightTimer?.cancel());

    final now = _now();
    final todayKey = DailyPuzzleGenerator.dateKeyFor(now);
    final daily = _repo.loadDaily();
    final maxSeen = daily.maxDateSeen;
    final rollback = maxSeen != null && todayKey.compareTo(maxSeen) < 0;
    final effectiveKey = rollback ? maxSeen : todayKey;
    final activeSave = _repo.loadActiveDailySave();

    // Schedule midnight rollover refresh & sync persisted clock state.
    _scheduleMidnightRollover(now);
    Future.microtask(syncClock);

    return DailyState(
      effectiveDateKey: effectiveKey,
      daily: daily,
      hasActiveSave: activeSave != null && activeSave.dateKey == effectiveKey,
      clockRollback: rollback,
    );
  }

  void _scheduleMidnightRollover(DateTime now) {
    _midnightTimer?.cancel();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final delay = nextMidnight.difference(now) + const Duration(seconds: 1);
    _midnightTimer = Timer(delay, () => unawaited(syncClock()));
  }

  Future<void> syncClock() async {
    final now = _now();
    final res = await _repo.syncClock(now);
    final activeSave = _repo.loadActiveDailySave();
    _scheduleMidnightRollover(now);
    state = DailyState(
      effectiveDateKey: res.effectiveDateKey,
      daily: res.daily,
      hasActiveSave:
          activeSave != null && activeSave.dateKey == res.effectiveDateKey,
      clockRollback: res.clockRollback,
    );
  }

  void refreshActiveSaveFlag() {
    final activeSave = _repo.loadActiveDailySave();
    state = DailyState(
      effectiveDateKey: state.effectiveDateKey,
      daily: _repo.loadDaily(),
      hasActiveSave:
          activeSave != null && activeSave.dateKey == state.effectiveDateKey,
      clockRollback: state.clockRollback,
    );
  }

  Future<({int coinsAwarded, int newStreak})> recordCompletion({
    required String dateKey,
    required int stars,
    required int score,
    required int movesUsed,
    required List<String> newWords,
    required String bestWord,
    required int bestWordScore,
  }) async {
    final res = await _repo.recordDailyCompletion(
      dateKey: dateKey,
      stars: stars,
      score: score,
      movesUsed: movesUsed,
      newWords: newWords,
      bestWord: bestWord,
      bestWordScore: bestWordScore,
      now: _now(),
    );
    ref.read(progressNotifierProvider.notifier).refresh();
    state = DailyState(
      effectiveDateKey: state.effectiveDateKey,
      daily: res.daily,
      hasActiveSave: false,
      clockRollback: state.clockRollback,
    );
    return (coinsAwarded: res.coinsAwarded, newStreak: res.newStreak);
  }

  Future<void> recordFailure({
    required String dateKey,
    required int score,
    required int movesUsed,
  }) async {
    final daily = await _repo.recordDailyFailure(
      dateKey: dateKey,
      score: score,
      movesUsed: movesUsed,
    );
    state = DailyState(
      effectiveDateKey: state.effectiveDateKey,
      daily: daily,
      hasActiveSave: false,
      clockRollback: state.clockRollback,
    );
  }

  Future<void> dismissStreakEndedNotice() async {
    final daily = await _repo.dismissStreakEndedNotice();
    state = DailyState(
      effectiveDateKey: state.effectiveDateKey,
      daily: daily,
      hasActiveSave: state.hasActiveSave,
      clockRollback: state.clockRollback,
    );
  }

  static Duration timeUntilMidnight(DateTime now) {
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final diff = nextMidnight.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  static String formatCountdown(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 86400);
    final h = (totalSecs ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSecs % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}

final dailyNotifierProvider = NotifierProvider<DailyNotifier, DailyState>(
  DailyNotifier.new,
);
