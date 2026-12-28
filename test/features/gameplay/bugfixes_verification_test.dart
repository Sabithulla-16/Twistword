import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/storage/app_storage_store.dart';
import 'package:twistword/core/storage/daily_repository.dart';
import 'package:twistword/core/storage/progress_repository.dart';
import 'package:twistword/core/storage/storage_models.dart';
import 'package:twistword/features/daily/daily_puzzle_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/game_engine.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  group('DST-safe calendar arithmetic (Bug #8)', () {
    test('handles spring-forward and fall-back transitions accurately', () {
      // Across US DST spring forward (2026-03-08) and fall back (2026-11-01)
      expect(DailyPuzzleGenerator.addDays('2026-03-09', -1), '2026-03-08');
      expect(DailyPuzzleGenerator.addDays('2026-03-08', -1), '2026-03-07');
      expect(DailyPuzzleGenerator.addDays('2026-11-02', -1), '2026-11-01');
      expect(DailyPuzzleGenerator.addDays('2026-11-01', -1), '2026-10-31');
      expect(
        DailyPuzzleGenerator.calendarDaysBetween('2026-03-07', '2026-03-09'),
        2,
      );
      expect(
        DailyPuzzleGenerator.calendarDaysBetween('2026-10-31', '2026-11-02'),
        2,
      );
      expect(
        DailyPuzzleGenerator.calendarDaysBetween('2026-12-31', '2027-01-01'),
        1,
      );
    });
  });

  group('Corrupt save backup (Bug #6)', () {
    test('preserves raw corrupt payload and never overwrites backup', () async {
      SharedPreferences.setMockInitialValues({
        AppStorageStore.dataKey: '{not valid json!!!',
      });
      final prefs = await SharedPreferences.getInstance();
      final store = AppStorageStore(prefs);

      // Failed parse triggers backup
      final data = store.readData();
      expect(data.progress.coins, 0);
      expect(
        store.readBackup(AppStorageStore.dataBackupKey),
        '{not valid json!!!',
      );

      // Writing fresh data preserves existing backup
      await store.writeData(
        data.copyWith(progress: data.progress.copyWith(coins: 42)),
      );
      expect(
        store.readBackup(AppStorageStore.dataBackupKey),
        '{not valid json!!!',
      );
      expect(store.readData().progress.coins, 42);

      // Later corruption does NOT overwrite the original backup
      await prefs.setString(AppStorageStore.dataKey, 'worse corrupt data');
      store.readData();
      expect(
        store.readBackup(AppStorageStore.dataBackupKey),
        '{not valid json!!!',
      );
    });
  });

  group('Streak Freeze & Daily clock safety (Bug #2)', () {
    Future<
      ({
        AppStorageStore store,
        PrefsDailyRepository dailyRepo,
        PrefsProgressRepository progRepo,
      })
    >
    makeRepos({
      required int streak,
      required String lastCompletedDate,
      required int freezes,
      String? maxDateSeen,
    }) async {
      final initial = AppSaveData(
        progress: PlayerProgress(streakFreezes: freezes),
        daily: DailyProgress(
          currentStreak: streak,
          bestStreak: streak,
          lastCompletedDate: lastCompletedDate,
          maxDateSeen: maxDateSeen ?? lastCompletedDate,
        ),
      );
      SharedPreferences.setMockInitialValues({
        AppStorageStore.dataKey: jsonEncode(initial.toJson()),
      });
      final prefs = await SharedPreferences.getInstance();
      final store = AppStorageStore(prefs);
      return (
        store: store,
        dailyRepo: PrefsDailyRepository(store),
        progRepo: PrefsProgressRepository(store),
      );
    }

    test('consumes 1 freeze per missed day and never double-charges', () async {
      final r = await makeRepos(
        streak: 5,
        lastCompletedDate: '2026-12-01',
        freezes: 2,
      );

      // Missed 2026-12-02 -> uses 1 freeze, keeps streak=5
      final res1 = await r.dailyRepo.syncClock(DateTime(2026, 12, 3, 10));
      expect(res1.daily.currentStreak, 5);
      expect(r.progRepo.loadProgress().streakFreezes, 1);
      expect(res1.daily.streakCoveredThroughDate, '2026-12-02');

      // Calling syncClock again on 2026-12-03 must NOT charge again
      final res2 = await r.dailyRepo.syncClock(DateTime(2026, 12, 3, 18));
      expect(res2.daily.currentStreak, 5);
      expect(r.progRepo.loadProgress().streakFreezes, 1);
    });

    test(
      'resets streak and keeps freezes when not enough for all missed days',
      () async {
        final r = await makeRepos(
          streak: 5,
          lastCompletedDate: '2026-12-01',
          freezes: 1,
        );

        // Missed 2026-12-02 and 2026-12-03 (2 missed days, only 1 freeze)
        final res = await r.dailyRepo.syncClock(DateTime(2026, 12, 4, 10));
        expect(res.daily.currentStreak, 0);
        expect(res.daily.streakEndedNotice, isTrue);
        expect(r.progRepo.loadProgress().streakFreezes, 1);
      },
    );

    test(
      'recordDailyCompletion consumes freeze if syncClock did not run',
      () async {
        final r = await makeRepos(
          streak: 4,
          lastCompletedDate: '2026-12-01',
          freezes: 1,
        );

        final res = await r.dailyRepo.recordDailyCompletion(
          dateKey: '2026-12-03',
          stars: 3,
          score: 120,
          movesUsed: 4,
          newWords: const ['CAT'],
          bestWord: 'CAT',
          bestWordScore: 30,
          now: DateTime(2026, 12, 3, 12),
        );
        expect(res.newStreak, 5);
        expect(r.progRepo.loadProgress().streakFreezes, 0);
        expect(res.daily.streakCoveredThroughDate, isNull);
      },
    );

    test('clock rollback does not consume freezes', () async {
      final r = await makeRepos(
        streak: 5,
        lastCompletedDate: '2026-12-05',
        freezes: 2,
        maxDateSeen: '2026-12-10',
      );

      final res = await r.dailyRepo.syncClock(DateTime(2026, 12, 7, 12));
      expect(res.clockRollback, isTrue);
      expect(r.progRepo.loadProgress().streakFreezes, 2);
      expect(res.daily.maxDateSeen, '2026-12-10');
    });
  });

  group(
    'Engine power-ups, paid refunds & separate ad caps (Bugs #1, #4, #5)',
    () {
      GameEngine makeEngine() {
        final dict = Dictionary.fromWordList('CAT\nDOG\nSUN\nMAP');
        final board = Board(
          rows: 3,
          cols: 3,
          cells: [
            [
              const Tile(id: 1, letter: 'C'),
              const Tile(id: 2, letter: 'A'),
              const Tile(id: 3, letter: 'T'),
            ],
            [
              const Tile(id: 4, letter: 'D'),
              const Tile(id: 5, letter: 'O'),
              const Tile(id: 6, letter: 'G'),
            ],
            [
              const Tile(id: 7, letter: 'S'),
              const Tile(id: 8, letter: 'U'),
              const Tile(id: 9, letter: 'N'),
            ],
          ],
        );
        return GameEngine(
          level: const LevelDef(
            id: 1,
            chapter: 1,
            rules: [],
            goal: WordsGoal(3),
            maxMoves: 6,
            seed: 42,
          ),
          dictionary: dict,
          initialBoardOverride: board,
        );
      }

      test(
        'spends free/ad hints first, refunds paid hints exactly once, survives restart',
        () {
          final engine = makeEngine();
          // Start: 3 free hints, 0 paid
          expect(engine.grantPurchasedHints(2), isTrue); // 3 free + 2 paid = 5
          expect(engine.hintsLeft, 5);
          expect(engine.paidHintsLeft, 2);

          // Watch ad for +3 hints (total 8, still 2 paid)
          expect(engine.grantAdHintRefill(), isTrue);
          expect(engine.hintsLeft, 8);
          expect(engine.paidHintsLeft, 2);

          // Serialize & resume (simulates app restart)
          final json = engine.snapshot().toJson();
          final resumedSnap = GameSnapshot.fromJson(json);
          expect(resumedSnap.paidHintsLeft, 2);

          final resumed = GameEngine(
            level: engine.level,
            dictionary: engine.dictionary,
            resumeSnapshot: resumedSnap,
          );

          // Refund returns ONLY the 2 paid hints (never free or ad-earned)
          final refund1 = resumed.claimUnusedPaidPowerUps();
          expect(refund1.hints, 2);
          expect(refund1.shuffles, 0);
          expect(refund1.undos, 0);

          // Second refund is a no-op (exactly once)
          final refund2 = resumed.claimUnusedPaidPowerUps();
          expect(refund2.hints, 0);
        },
      );

      test('hints and shuffles have separate ad-refill limits of 3 each', () {
        final engine = makeEngine();
        expect(engine.grantAdHintRefill(), isTrue);
        expect(engine.grantAdHintRefill(), isTrue);
        expect(engine.grantAdHintRefill(), isTrue);
        expect(engine.grantAdHintRefill(), isFalse); // capped at 3

        // Shuffles STILL have their full 3 ad refills available!
        expect(engine.grantShuffleRefill(2, countAsAdRefill: true), isTrue);
        expect(engine.grantShuffleRefill(2, countAsAdRefill: true), isTrue);
        expect(engine.grantShuffleRefill(2, countAsAdRefill: true), isTrue);
        expect(engine.grantShuffleRefill(2, countAsAdRefill: true), isFalse);
      });

      test(
        'grantPurchasedUndos unlocks undo when undosLeft is 0 and move exists',
        () {
          final engine = makeEngine();
          expect(engine.hasUndoMove, isFalse);
          final sub = engine.submit([
            const Position(0, 0),
            const Position(0, 1),
            const Position(0, 2),
          ]);
          expect(sub.isValid, isTrue);
          expect(engine.hasUndoMove, isTrue);
          expect(engine.grantPurchasedUndos(1), isTrue);
          expect(engine.paidUndosLeft, 1);
          expect(engine.undo(), isTrue);
          expect(engine.hasUndoMove, isFalse);
        },
      );

      test('old snapshot without paid/shuffleAd fields loads cleanly', () {
        final engine = makeEngine();
        final json = engine.snapshot().toJson()
          ..remove('shuffleAdRefillsUsed')
          ..remove('paidHintsLeft')
          ..remove('paidShufflesLeft')
          ..remove('paidUndosLeft')
          ..remove('paidRefunded');
        final parsed = GameSnapshot.fromJson(json);
        expect(parsed.shuffleAdRefillsUsed, 0);
        expect(parsed.paidHintsLeft, 0);
        expect(parsed.paidShufflesLeft, 0);
        expect(parsed.paidUndosLeft, 0);
        expect(parsed.paidRefunded, isFalse);
      });
    },
  );

  group('Total levels constant & 5x20 campaign (Items #10 & #15)', () {
    test('ChapterInfo defines 5 chapters x 20 levels = 100 total', () {
      expect(GameConfig.totalLevels, 100);
      expect(ChapterInfo.totalLevels, 100);
      expect(ChapterInfo.levelsPerChapter, 20);
      expect(ChapterInfo.all.length, 5);
      for (var i = 0; i < 5; i++) {
        final ch = ChapterInfo.all[i];
        expect(ch.endLevel - ch.startLevel + 1, 20);
        expect(ChapterInfo.isBossLevel(ch.endLevel), isTrue);
      }
    });
  });
}
