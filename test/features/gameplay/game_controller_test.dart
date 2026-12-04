import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/haptics/haptics_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/controller/game_controller.dart';
import 'package:twistword/features/gameplay/engine/board_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  test(
    'GameController manages playing -> animating -> completed and autosave',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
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
      );
      addTearDown(container.dispose);

      container.read(gameAssetsProvider.notifier).state = assets;

      final ctrl = container.read(gameControllerProvider.notifier);
      ctrl.setDelayOverride((_) async {});

      await ctrl.startLevel(1, resumeIfSaved: false);
      var st = container.read(gameControllerProvider);
      expect(st.phase, ControllerPhase.playing);
      expect(st.movesLeft, greaterThanOrEqualTo(6));

      // Pause and resume
      ctrl.pause();
      expect(
        container.read(gameControllerProvider).phase,
        ControllerPhase.paused,
      );
      ctrl.resume();
      expect(
        container.read(gameControllerProvider).phase,
        ControllerPhase.playing,
      );

      // Play valid words until completed
      var outerSafety = 0;
      while (container.read(gameControllerProvider).phase ==
              ControllerPhase.playing &&
          outerSafety++ < 15) {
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
      }

      st = container.read(gameControllerProvider);
      expect(st.phase, ControllerPhase.completed);
      expect(
        container.read(gameSaveRepositoryProvider).loadActiveSave(),
        isNull,
      );
    },
  );
}
