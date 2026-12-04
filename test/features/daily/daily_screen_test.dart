import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/app_storage_store.dart';
import 'package:twistword/core/storage/storage_models.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/daily/daily_challenge_screen.dart';
import 'package:twistword/features/daily/daily_puzzle_generator.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/controller/game_controller.dart';
import 'package:twistword/features/gameplay/engine/board_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/gameplay/widgets/game_header_bar.dart';
import 'package:twistword/features/home/home_screen.dart';
import 'package:twistword/features/rule_intro/rule_intro_modal.dart';

void main() {
  late GameAssets assets;

  setUpAll(() async {
    final dictRaw = await File('assets/dictionary/words.txt').readAsString();
    assets = GameAssets(
      dictionary: Dictionary.fromWordList(dictRaw),
      levels: const [],
    );
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(412, 915)]) {
      testWidgets(
        'DailyChallengeScreen renders without overflow in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          final router = GoRouter(
            initialLocation: AppRoutes.daily,
            routes: [
              GoRoute(
                path: AppRoutes.daily,
                builder: (_, _) => const DailyChallengeScreen(),
              ),
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const Scaffold(body: Text('Home')),
              ),
              GoRoute(
                path: AppRoutes.dailyGame,
                builder: (_, _) => const Scaffold(body: Text('DailyGame')),
              ),
            ],
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedPreferencesProvider.overrideWithValue(prefs),
                clockProvider.overrideWithValue(
                  () => DateTime(2026, 12, 4, 14),
                ),
                audioServiceProvider.overrideWithValue(
                  AudioService(
                    isSfxEnabled: () => false,
                    isMusicEnabled: () => false,
                    enabled: false,
                  ),
                ),
              ],
              child: MaterialApp.router(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: mode,
                routerConfig: router,
              ),
            ),
          );

          final container = ProviderScope.containerOf(
            tester.element(find.byType(DailyChallengeScreen)),
          );
          container.read(gameAssetsProvider.notifier).state = assets;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));

          expect(find.text('Daily Challenge'), findsOneWidget);
          expect(find.text('PLAY'), findsOneWidget);
          expect(find.textContaining('Next challenge in'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'Home Daily card displays notStarted, inProgress, and completed states',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = AppStorageStore(prefs);

      Future<void> pumpHome() async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 14)),
              audioServiceProvider.overrideWithValue(
                AudioService(
                  isSfxEnabled: () => false,
                  isMusicEnabled: () => false,
                  enabled: false,
                ),
              ),
            ],
            child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
          ),
        );
        await tester.pump();
      }

      // 1. Not started
      await pumpHome();
      expect(find.text('Play'), findsOneWidget);

      // 2. In progress
      await store.writeActiveDailySave(
        const ActiveDailySave(dateKey: '2026-12-04', snapshot: {'score': 20}),
      );
      await pumpHome();
      expect(find.text('Resume'), findsOneWidget);

      // 3. Completed
      await store.clearActiveDailySave();
      await store.writeData(
        const AppSaveData(
          daily: DailyProgress(
            currentStreak: 3,
            bestStreak: 3,
            totalCompleted: 3,
            lastCompletedDate: '2026-12-04',
            maxDateSeen: '2026-12-04',
            history: {
              '2026-12-04': DailyDayRecord(
                status: DailyDayStatus.completed,
                stars: 3,
                score: 160,
                coinsAwarded: 35,
              ),
            },
          ),
        ),
      );
      await pumpHome();
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('3'), findsWidgets);
    },
  );

  testWidgets(
    'Daily mode uses GameMode.daily, never shows Level 00, and never alters level progression',
    (tester) async {
      BoardGenerator.runInIsolate = false;
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final levelPattern = RegExp(r'\blevel\s*\d+', caseSensitive: false);

      final dailyLevel = DailyPuzzleGenerator.levelForDate(
        '2026-12-04',
        assets.dictionary,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            gameAssetsProvider.overrideWith((ref) => assets),
            audioServiceProvider.overrideWithValue(
              AudioService(
                isSfxEnabled: () => false,
                isMusicEnabled: () => false,
                enabled: false,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  GameHeaderBar(
                    level: dailyLevel,
                    rules: RuleSet(RuleRegistry.fromSpecs(dailyLevel.rules)),
                    score: 50,
                    movesLeft: 8,
                    foundWordsCount: 2,
                    foundQualifyingWordsCount: 2,
                    starsPreview: 3,
                    isDaily: true,
                    dailyDateKey: '2026-12-04',
                    onPause: () {},
                    onRuleInfo: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Daily Challenge'), findsOneWidget);
      expect(find.text('Fri, 4 Dec'), findsOneWidget);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(levelPattern.hasMatch(text.data ?? ''), isFalse);
      }

      // RuleIntroModal in daily mode shows "TODAY'S TWIST", never "LEVEL 00".
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('rule_intro'),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            gameAssetsProvider.overrideWith((ref) => assets),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: RuleIntroModal(
                level: dailyLevel,
                isDaily: true,
                primaryLabel: 'GOT IT',
                secondaryLabel: 'Close',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text("TODAY'S TWIST"), findsOneWidget);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(levelPattern.hasMatch(text.data ?? ''), isFalse);
      }

      // GameController daily mode sets GameMode.daily and leaves level progression intact.
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          gameAssetsProvider.overrideWith((ref) => assets),
          audioServiceProvider.overrideWithValue(
            AudioService(
              isSfxEnabled: () => false,
              isMusicEnabled: () => false,
              enabled: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(gameControllerProvider.notifier)
          .startDaily('2026-12-04');
      expect(container.read(gameControllerProvider).mode, GameMode.daily);

      final dailyRepo = container.read(dailyRepositoryProvider);
      await dailyRepo.recordDailyCompletion(
        dateKey: '2026-12-04',
        stars: 3,
        score: 200,
        movesUsed: 4,
        newWords: ['STAR'],
        bestWord: 'STAR',
        bestWordScore: 30,
        now: DateTime(2026, 12, 4, 15),
      );
      final progress = container
          .read(progressRepositoryProvider)
          .loadProgress();
      expect(progress.highestUnlockedLevel, 1);
      expect(progress.levels, isEmpty);
    },
  );
}
