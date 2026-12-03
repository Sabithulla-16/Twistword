import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/haptics/haptics_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/controller/game_controller.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';

void main() {
  late GameAssets assets;

  setUpAll(() async {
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

      ctrl.startLevel(1, resumeIfSaved: false);
      var st = container.read(gameControllerProvider);
      expect(st.phase, ControllerPhase.playing);
      expect(st.movesLeft, 8);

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

      // Use letter-by-letter hint and tap revealed tiles until completed
      while (container.read(gameControllerProvider).phase ==
          ControllerPhase.playing) {
        var safety = 0;
        while (!container.read(gameControllerProvider).isCurrentWordValid &&
            safety++ < 10) {
          ctrl.hint();
          final hp = container.read(gameControllerProvider).hintPath;
          if (hp.isEmpty) break;
          ctrl.selectTile(hp.last);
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
