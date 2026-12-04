import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/storage/app_storage_store.dart';
import 'package:twistword/core/storage/daily_repository.dart';
import 'package:twistword/core/storage/progress_repository.dart';
import 'package:twistword/core/storage/storage_models.dart';

void main() {
  late SharedPreferences prefs;
  late AppStorageStore store;
  late PrefsDailyRepository dailyRepo;
  late PrefsProgressRepository progressRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = AppStorageStore(prefs);
    dailyRepo = PrefsDailyRepository(store);
    progressRepo = PrefsProgressRepository(store);
  });

  test(
    'Consecutive streaks, month boundary, leap day, and gap reset',
    () async {
      // Leap day progression: 2024-02-28 -> 2024-02-29 -> 2024-03-01
      final d1 = DateTime(2024, 2, 28, 10);
      await dailyRepo.syncClock(d1);
      final r1 = await dailyRepo.recordDailyCompletion(
        dateKey: '2024-02-28',
        stars: 3,
        score: 150,
        movesUsed: 3,
        newWords: const ['STAR'],
        bestWord: 'STAR',
        bestWordScore: 30,
        now: d1,
      );
      expect(r1.newStreak, 1);
      expect(r1.coinsAwarded, 25); // 20 + 5*1

      final d2 = DateTime(2024, 2, 29, 10);
      await dailyRepo.syncClock(d2);
      final r2 = await dailyRepo.recordDailyCompletion(
        dateKey: '2024-02-29',
        stars: 2,
        score: 180,
        movesUsed: 4,
        newWords: const ['STONE'],
        bestWord: 'STONE',
        bestWordScore: 40,
        now: d2,
      );
      expect(r2.newStreak, 2);
      expect(r2.coinsAwarded, 30); // 20 + 5*2

      final d3 = DateTime(2024, 3, 1, 10);
      await dailyRepo.syncClock(d3);
      final r3 = await dailyRepo.recordDailyCompletion(
        dateKey: '2024-03-01',
        stars: 3,
        score: 210,
        movesUsed: 3,
        newWords: const [],
        bestWord: '',
        bestWordScore: 0,
        now: d3,
      );
      expect(r3.newStreak, 3);
      expect(r3.coinsAwarded, 35); // 20 + 5*3

      // Duplicate completion same day awards 0 coins
      final dup = await dailyRepo.recordDailyCompletion(
        dateKey: '2024-03-01',
        stars: 3,
        score: 300,
        movesUsed: 2,
        newWords: const [],
        bestWord: '',
        bestWordScore: 0,
        now: d3,
      );
      expect(dup.coinsAwarded, 0);

      // Daily stars never alter campaign totalStars, while coins are credited.
      final p = progressRepo.loadProgress();
      expect(p.totalStars, 0);
      expect(p.coins, 25 + 30 + 35);

      // Skip 2024-03-02 -> open on 2024-03-03 -> streak resets & notice set
      final gap = await dailyRepo.syncClock(DateTime(2024, 3, 3, 9));
      expect(gap.daily.currentStreak, 0);
      expect(gap.daily.bestStreak, 3);
      expect(gap.daily.streakEndedNotice, isTrue);
    },
  );

  test(
    'Clock rollback is detected and stale active daily save is discarded',
    () async {
      final day2 = DateTime(2026, 5, 10, 14);
      await dailyRepo.syncClock(day2);
      await dailyRepo.saveActiveDailyGame(
        const ActiveDailySave(dateKey: '2026-05-10', snapshot: {'score': 42}),
      );
      expect(dailyRepo.loadActiveDailySave()?.dateKey, '2026-05-10');

      // Clock rolled back to 2026-05-08 -> blocked from claiming rewards
      final rolledBack = await dailyRepo.syncClock(DateTime(2026, 5, 8, 12));
      expect(rolledBack.clockRollback, isTrue);
      expect(rolledBack.effectiveDateKey, '2026-05-10');

      final blocked = await dailyRepo.recordDailyCompletion(
        dateKey: '2026-05-08',
        stars: 3,
        score: 100,
        movesUsed: 3,
        newWords: const [],
        bestWord: '',
        bestWordScore: 0,
        now: DateTime(2026, 5, 8, 12),
      );
      expect(blocked.coinsAwarded, 0);

      // Advance to next day -> stale 2026-05-10 active save is discarded
      await dailyRepo.syncClock(DateTime(2026, 5, 11, 8));
      expect(dailyRepo.loadActiveDailySave(), isNull);
    },
  );

  test('Schema v3 migrates cleanly to v4 with empty DailyProgress', () async {
    await prefs.setString(
      AppStorageStore.dataKey,
      '{"version":3,"onboardingDone":true,"progress":{"highestUnlockedLevel":10}}',
    );
    final migrated = store.readData();
    expect(migrated.version, AppSaveData.currentVersion);
    expect(migrated.progress.highestUnlockedLevel, 10);
    expect(migrated.daily, const DailyProgress());
  });
}
