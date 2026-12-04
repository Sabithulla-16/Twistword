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
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/home/home_screen.dart';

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
}
