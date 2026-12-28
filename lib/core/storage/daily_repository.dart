import '../../features/daily/daily_puzzle_generator.dart';
import 'app_storage_store.dart';
import 'progress_repository.dart';
import 'storage_models.dart';

/// Persistence and streak/clock-safety logic for Daily Challenge.
abstract interface class DailyRepository {
  DailyProgress loadDaily();
  ActiveDailySave? loadActiveDailySave();
  Future<void> saveActiveDailyGame(ActiveDailySave save);
  Future<void> clearActiveDailyGame();

  /// Syncs local clock against `maxDateSeen`, discards stale unfinished saves,
  /// consumes Streak Freezes for missed days if sufficient, or resets broken
  /// streaks while keeping freezes when insufficient.
  Future<({DailyProgress daily, String effectiveDateKey, bool clockRollback})>
  syncClock(DateTime now);

  /// Records a completed daily puzzle for [dateKey], awarding coins once per
  /// day (`20 + 5 * min(streak, 7)`). Never modifies campaign `totalStars`.
  Future<({DailyProgress daily, int coinsAwarded, int newStreak})>
  recordDailyCompletion({
    required String dateKey,
    required int stars,
    required int score,
    required int movesUsed,
    required List<String> newWords,
    required String bestWord,
    required int bestWordScore,
    required DateTime now,
  });

  /// Records a failed attempt on [dateKey] (only if not yet completed today).
  Future<DailyProgress> recordDailyFailure({
    required String dateKey,
    required int score,
    required int movesUsed,
  });

  Future<DailyProgress> dismissStreakEndedNotice();
}

class PrefsDailyRepository implements DailyRepository {
  PrefsDailyRepository(this._store);

  final AppStorageStore _store;

  @override
  DailyProgress loadDaily() => _store.readData().daily;

  @override
  ActiveDailySave? loadActiveDailySave() => _store.readActiveDailySave();

  @override
  Future<void> saveActiveDailyGame(ActiveDailySave save) =>
      _store.writeActiveDailySave(save);

  @override
  Future<void> clearActiveDailyGame() => _store.clearActiveDailySave();

  /// Evaluates missed days between the last completed/covered date and
  /// [effectiveKey] (up to yesterday). Each missed day costs 1 streak freeze.
  /// If freezes are insufficient for ALL missed days, the streak resets and
  /// freezes remain untouched. Never charges twice for the same day.
  ({DailyProgress daily, PlayerProgress progress, bool changed})
  _applyStreakFreezes({
    required DailyProgress daily,
    required PlayerProgress progress,
    required String effectiveKey,
  }) {
    final last = daily.lastCompletedDate;
    if (last == null || daily.currentStreak <= 0) {
      return (daily: daily, progress: progress, changed: false);
    }

    final covered = daily.streakCoveredThroughDate;
    final anchor = (covered != null && covered.compareTo(last) > 0)
        ? covered
        : last;
    final yesterdayKey = DailyPuzzleGenerator.addDays(effectiveKey, -1);
    final missedDays = DailyPuzzleGenerator.calendarDaysBetween(
      anchor,
      yesterdayKey,
    );

    if (missedDays <= 0) {
      return (daily: daily, progress: progress, changed: false);
    }

    if (progress.streakFreezes >= missedDays) {
      // Enough freezes to cover every missed day: consume & keep streak.
      return (
        daily: daily.copyWith(streakCoveredThroughDate: yesterdayKey),
        progress: progress.copyWith(
          streakFreezes: progress.streakFreezes - missedDays,
        ),
        changed: true,
      );
    }

    // Not enough freezes for all missed days: reset streak, keep freezes.
    return (
      daily: daily.copyWith(
        currentStreak: 0,
        streakEndedNotice: true,
        clearStreakCoveredThroughDate: true,
      ),
      progress: progress,
      changed: true,
    );
  }

  @override
  Future<({DailyProgress daily, String effectiveDateKey, bool clockRollback})>
  syncClock(DateTime now) async {
    final data = _store.readData();
    var daily = data.daily;
    var progress = data.progress;
    final todayKey = DailyPuzzleGenerator.dateKeyFor(now);

    final maxSeen = daily.maxDateSeen;
    final clockRollback = maxSeen != null && todayKey.compareTo(maxSeen) < 0;
    final effectiveKey = clockRollback ? maxSeen : todayKey;

    var changed = false;
    if (!clockRollback && maxSeen != todayKey) {
      daily = daily.copyWith(maxDateSeen: todayKey);
      changed = true;
    }

    // Discard stale unfinished daily save from an earlier date.
    final activeSave = _store.readActiveDailySave();
    if (activeSave != null && activeSave.dateKey != effectiveKey) {
      await _store.clearActiveDailySave();
    }

    // Evaluate missed days & apply streak freezes (skipped during rollback).
    if (!clockRollback) {
      final freezeRes = _applyStreakFreezes(
        daily: daily,
        progress: progress,
        effectiveKey: effectiveKey,
      );
      if (freezeRes.changed) {
        daily = freezeRes.daily;
        progress = freezeRes.progress;
        changed = true;
      }
    }

    if (changed) {
      await _store.writeData(data.copyWith(daily: daily, progress: progress));
    }

    return (
      daily: daily,
      effectiveDateKey: effectiveKey,
      clockRollback: clockRollback,
    );
  }

  @override
  Future<({DailyProgress daily, int coinsAwarded, int newStreak})>
  recordDailyCompletion({
    required String dateKey,
    required int stars,
    required int score,
    required int movesUsed,
    required List<String> newWords,
    required String bestWord,
    required int bestWordScore,
    required DateTime now,
  }) async {
    final data = _store.readData();
    var daily = data.daily;
    var progress = data.progress;
    final todayKey = DailyPuzzleGenerator.dateKeyFor(now);
    final clockRollback =
        daily.maxDateSeen != null && todayKey.compareTo(daily.maxDateSeen!) < 0;

    final existing = daily.history[dateKey];
    if (existing != null && existing.status == DailyDayStatus.completed) {
      return (daily: daily, coinsAwarded: 0, newStreak: daily.currentStreak);
    }
    if (clockRollback) {
      return (daily: daily, coinsAwarded: 0, newStreak: daily.currentStreak);
    }

    // Apply any uncharged missed-day freezes before incrementing the streak
    // (safe & idempotent even if syncClock() already ran today).
    final freezeRes = _applyStreakFreezes(
      daily: daily,
      progress: progress,
      effectiveKey: dateKey,
    );
    daily = freezeRes.daily;
    progress = freezeRes.progress;

    final yesterdayKey = DailyPuzzleGenerator.addDays(dateKey, -1);
    final last = daily.lastCompletedDate;
    final covered = daily.streakCoveredThroughDate;
    final anchor =
        (last != null && covered != null && covered.compareTo(last) > 0)
        ? covered
        : last;
    final continuesStreak = daily.currentStreak > 0 && anchor == yesterdayKey;
    final newStreak = continuesStreak ? daily.currentStreak + 1 : 1;
    final bestStreak = newStreak > daily.bestStreak
        ? newStreak
        : daily.bestStreak;
    final clampedStreakBonus = newStreak < 7 ? newStreak : 7;
    final coins = 20 + 5 * clampedStreakBonus;

    final updatedHistory = Map<String, DailyDayRecord>.from(daily.history);
    updatedHistory[dateKey] = DailyDayRecord(
      status: DailyDayStatus.completed,
      stars: stars.clamp(1, 3),
      score: score,
      movesUsed: movesUsed,
      completedAt: now.toUtc().toIso8601String(),
      coinsAwarded: coins,
    );

    daily = daily.copyWith(
      history: updatedHistory,
      currentStreak: newStreak,
      bestStreak: bestStreak,
      totalCompleted: daily.totalCompleted + 1,
      bestScore: score > daily.bestScore ? score : daily.bestScore,
      lastCompletedDate: dateKey,
      clearStreakCoveredThroughDate: true,
      maxDateSeen:
          (daily.maxDateSeen == null ||
              dateKey.compareTo(daily.maxDateSeen!) > 0)
          ? dateKey
          : daily.maxDateSeen,
      streakEndedNotice: false,
    );

    // Award coins and record discovered words in PlayerProgress (never alter totalStars).
    final collectionSet = LinkedHashSetWrapper.merge(
      progress.wordCollection,
      newWords,
    );
    final updatedEntries = Map<String, WordEntry>.from(progress.wordEntries);
    final nowIso = now.toUtc().toIso8601String();
    for (final w in newWords) {
      final upper = w.trim().toUpperCase();
      if (upper.isEmpty) continue;
      if (!updatedEntries.containsKey(upper)) {
        updatedEntries[upper] = WordEntry(
          word: upper,
          firstFoundAt: nowIso,
          timesFound: 1,
          bestScore: upper == bestWord.toUpperCase() ? bestWordScore : 0,
          levelId: 0,
        );
      }
    }
    final prevStats = progress.stats;
    progress = progress.copyWith(
      coins: progress.coins + coins,
      wordCollection: collectionSet,
      wordEntries: updatedEntries,
      stats: prevStats.copyWith(
        wordsFound: updatedEntries.length,
        bestWord: bestWordScore > prevStats.bestWordScore
            ? bestWord
            : prevStats.bestWord,
        bestWordScore: bestWordScore > prevStats.bestWordScore
            ? bestWordScore
            : prevStats.bestWordScore,
      ),
    );

    await _store.writeData(data.copyWith(daily: daily, progress: progress));
    await _store.clearActiveDailySave();

    return (daily: daily, coinsAwarded: coins, newStreak: newStreak);
  }

  @override
  Future<DailyProgress> recordDailyFailure({
    required String dateKey,
    required int score,
    required int movesUsed,
  }) async {
    final data = _store.readData();
    var daily = data.daily;
    final existing = daily.history[dateKey];
    if (existing != null && existing.status == DailyDayStatus.completed) {
      return daily;
    }
    final updatedHistory = Map<String, DailyDayRecord>.from(daily.history);
    updatedHistory[dateKey] = DailyDayRecord(
      status: DailyDayStatus.failed,
      score: score,
      movesUsed: movesUsed,
    );
    daily = daily.copyWith(history: updatedHistory);
    await _store.writeData(data.copyWith(daily: daily));
    await _store.clearActiveDailySave();
    return daily;
  }

  @override
  Future<DailyProgress> dismissStreakEndedNotice() async {
    final data = _store.readData();
    if (!data.daily.streakEndedNotice) return data.daily;
    final updated = data.daily.copyWith(streakEndedNotice: false);
    await _store.writeData(data.copyWith(daily: updated));
    return updated;
  }
}
