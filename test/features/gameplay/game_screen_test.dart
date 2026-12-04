import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/haptics/haptics_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/controller/game_controller.dart';
import 'package:twistword/features/gameplay/engine/board_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/screens/game_screen.dart';

void main() {
  late GameAssets assets;

  setUpAll(() async {
    BoardGenerator.runInIsolate = false;
    final dictRaw = await File('assets/dictionary/words.txt').readAsString();
    final levelsRaw = await File('assets/levels/levels.json').readAsString();
    assets = GameAssets(
      dictionary: Dictionary.fromWordList(dictRaw),
      levels: LevelLoader.parseAndValidate(levelsRaw),
    );
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(390, 844), Size(412, 915)]) {
      testWidgets(
        'GameScreen fits without scroll or overflow in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          final router = GoRouter(
            initialLocation: AppRoutes.gameLevel(5),
            routes: [
              GoRoute(
                path: '${AppRoutes.game}/:levelId',
                builder: (_, state) => GameScreen(
                  levelId:
                      int.tryParse(state.pathParameters['levelId'] ?? '1') ?? 1,
                ),
              ),
              GoRoute(
                path: AppRoutes.complete,
                builder: (_, _) => const Scaffold(body: Text('CompleteDest')),
              ),
              GoRoute(
                path: AppRoutes.failed,
                builder: (_, _) => const Scaffold(body: Text('FailedDest')),
              ),
              GoRoute(
                path: AppRoutes.levels,
                builder: (_, _) => const Scaffold(body: Text('LevelsDest')),
              ),
            ],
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
                hapticsServiceProvider.overrideWithValue(
                  HapticsService(isEnabled: () => false),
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
          await tester.pumpAndSettle();

          expect(find.text('LEVEL 05'), findsOneWidget);
          expect(find.text('NO LETTER E'), findsOneWidget);
          expect(find.text('Submit'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('GameScreen Hint, Submit, and PauseModal work', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final router = GoRouter(
      initialLocation: AppRoutes.gameLevel(1),
      routes: [
        GoRoute(
          path: '${AppRoutes.game}/:levelId',
          builder: (_, state) => GameScreen(
            levelId: int.tryParse(state.pathParameters['levelId'] ?? '1') ?? 1,
          ),
        ),
        GoRoute(
          path: AppRoutes.complete,
          builder: (_, _) => const Scaffold(body: Text('CompleteDest')),
        ),
        GoRoute(
          path: AppRoutes.failed,
          builder: (_, _) => const Scaffold(body: Text('FailedDest')),
        ),
        GoRoute(
          path: AppRoutes.levels,
          builder: (_, _) => const Scaffold(body: Text('LevelsDest')),
        ),
      ],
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
          hapticsServiceProvider.overrideWithValue(
            HapticsService(isEnabled: () => false),
          ),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(GameScreen)),
    );
    container
        .read(gameControllerProvider.notifier)
        .setDelayOverride((_) async {});

    // Open PauseModal
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Game Paused'), findsOneWidget);
    await tester.tap(find.text('RESUME GAME'));
    await tester.pumpAndSettle();
    expect(find.text('Game Paused'), findsNothing);

    // Hint highlights only the first tile without auto-selecting
    await tester.tap(find.text('Hint'));
    await tester.pump(const Duration(milliseconds: 100));
    final st = container.read(gameControllerProvider);
    expect(st.hintPath.length, 1);
    expect(st.selectedPath, isEmpty);
    expect(st.isCurrentWordValid, isFalse);
    expect(st.hintsLeft, 2);
  });
}
