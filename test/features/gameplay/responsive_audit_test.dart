import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/haptics/haptics_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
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

  testWidgets('GameScreen adapts to 600x960 tablet-ish and textScaler 1.3', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 960);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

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
        child: MaterialApp(
          theme: AppTheme.light,
          home: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: GameScreen(levelId: 15),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('LEVEL 15'), findsOneWidget);
    expect(find.text('NO LETTER E'), findsOneWidget);
    expect(find.text('MIN LENGTH 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
