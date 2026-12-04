import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/app.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/haptics/haptics_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/controller/game_controller.dart';
import 'package:twistword/features/gameplay/engine/board_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/screens/game_screen.dart';
import 'package:twistword/features/home/progress_notifier.dart';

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

  testWidgets(
    'Full MVP flow: onboarding -> level 1 complete -> level 2 unlocked -> reset',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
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
          child: const TwistWordApp(),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(TwistWordApp)),
      );
      container.read(gameAssetsProvider.notifier).state = assets;
      container
          .read(gameControllerProvider.notifier)
          .setDelayOverride((_) async {});

      // Start at Onboarding (simulating Splash completion on first launch)
      container.read(routerProvider).go(AppRoutes.onboarding);
      await tester.pumpAndSettle();
      expect(find.text('Build Your Words'), findsOneWidget);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Ready for a twist?'), findsOneWidget);

      // Go to Level Select
      await tester.tap(find.text('Levels'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Your Level'), findsOneWidget);

      // Start Level 1
      await tester.tap(find.text('01'));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsOneWidget);

      // Play Level 1 to completion using solver-selected tiles + Submit
      final ctrl = container.read(gameControllerProvider.notifier);
      var safety = 0;
      while (container.read(gameControllerProvider).phase ==
              ControllerPhase.playing &&
          safety++ < 15) {
        final cur = container.read(gameControllerProvider);
        final best = BoardSolver.bestWordKeepingGoalReachable(
          board: cur.board!,
          rules: cur.rules,
          dictionary: assets.dictionary,
          goal: cur.level!.goal,
          currentScore: cur.score,
          foundWords: cur.foundWords,
          movesLeft: cur.movesLeft,
        )!;
        for (final pos in best.path) {
          ctrl.selectTile(pos);
        }
        await ctrl.submit();
        await tester.pumpAndSettle();
      }

      expect(find.text('Level Complete!'), findsOneWidget);
      expect(container.read(progressNotifierProvider).highestUnlockedLevel, 2);
      expect(
        container.read(progressNotifierProvider).levels[1]?.stars,
        greaterThan(0),
      );

      // Return to Level Select -> Level 2 is now PLAY
      await tester.tap(find.text('LEVEL SELECT'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Your Level'), findsOneWidget);
      expect(find.text('PLAY'), findsOneWidget);

      // Reset progress via Settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset Game Progress'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(container.read(progressNotifierProvider).highestUnlockedLevel, 1);
      expect(container.read(progressNotifierProvider).totalStars, 0);
    },
  );
}
