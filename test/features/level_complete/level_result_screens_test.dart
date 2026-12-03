import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/controller/game_controller.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/home/progress_notifier.dart';
import 'package:twistword/features/level_complete/level_complete_screen.dart';
import 'package:twistword/features/level_failed/level_failed_screen.dart';

class _FakeGameController extends GameController {
  _FakeGameController(this._initial);
  final GameUiState _initial;

  @override
  GameUiState build() => _initial;
}

void main() {
  const sampleLevel = LevelDef(
    id: 5,
    chapter: 1,
    goal: ScoreGoal(150),
    maxMoves: 8,
    seed: 40595,
  );

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'LevelCompleteScreen persists progress once and renders in $mode',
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
              gameControllerProvider.overrideWith(
                () => _FakeGameController(
                  const GameUiState(
                    phase: ControllerPhase.completed,
                    level: sampleLevel,
                    score: 180,
                    movesLeft: 4,
                    foundWords: ['STAR', 'TONE'],
                    bestWord: 'STAR',
                    bestWordScore: 30,
                    starsPreview: 3,
                  ),
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: const LevelCompleteScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Level Complete!'), findsOneWidget);
        expect(find.text('180'), findsOneWidget);
        expect(find.text('NEXT LEVEL'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final container = ProviderScope.containerOf(
          tester.element(find.byType(LevelCompleteScreen)),
        );
        final progress = container.read(progressNotifierProvider);
        expect(progress.levels[5]?.stars, 3);
        expect(progress.highestUnlockedLevel, 6);
        expect(progress.coins, 30);
      },
    );

    testWidgets('LevelFailedScreen renders encouraging UI in $mode', (
      tester,
    ) async {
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
            gameControllerProvider.overrideWith(
              () => _FakeGameController(
                const GameUiState(
                  phase: ControllerPhase.failed,
                  level: sampleLevel,
                  score: 90,
                  movesLeft: 0,
                  foundWords: ['STAR', 'TONE'],
                  starsPreview: 1,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: const LevelFailedScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Almost There!'), findsOneWidget);
      expect(find.text('TRY AGAIN'), findsOneWidget);
      expect(find.text('GET A HINT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
