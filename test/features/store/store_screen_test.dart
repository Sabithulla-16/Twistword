import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/ads/consent_service.dart';
import 'package:twistword/core/ads/network_status_service.dart';
import 'package:twistword/core/ads/rewarded_ad_service.dart';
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
import 'package:twistword/features/home/progress_notifier.dart';
import 'package:twistword/features/store/store_screen.dart';
import 'package:twistword/shared/widgets/app_bottom_nav.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in [
      const Size(360, 640),
      const Size(390, 844),
      const Size(412, 915),
    ]) {
      testWidgets('StoreScreen renders cleanly in $mode at $size', (
        tester,
      ) async {
        tester.view.physicalSize = size;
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
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: const StoreScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Store'), findsOneWidget);
        expect(find.text('Hint Pack (+3)'), findsOneWidget);
        expect(find.text('Shuffle Pack (+2)'), findsOneWidget);
        expect(find.text('Classic Coral'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Store purchases power-ups & themes and persists them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({
      'twistword_data_v1': '{"version":5,"progress":{"coins":250}}',
    });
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
        ],
        child: MaterialApp(theme: AppTheme.light, home: const StoreScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(StoreScreen)),
    );
    expect(container.read(progressNotifierProvider).coins, 250);

    // Buy Hint Pack (50 coins -> 200 left, +3 storedHints)
    await tester.tap(find.text('50').first);
    await tester.pumpAndSettle();
    expect(container.read(progressNotifierProvider).coins, 200);
    expect(container.read(progressNotifierProvider).storedHints, 3);

    // Buy Ocean Breeze theme (120 coins -> 80 left, selectedTheme = ocean)
    await tester.scrollUntilVisible(
      find.text('120 Coins').first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('120 Coins').first);
    await tester.pumpAndSettle();
    expect(container.read(progressNotifierProvider).coins, 80);
    expect(container.read(progressNotifierProvider).selectedTheme, 'ocean');
  });

  testWidgets('AppBottomNav has 5 tabs including Store', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: AppBottomNav(currentIndex: 2, onTap: (_) {}),
        ),
      ),
    );
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Levels'), findsOneWidget);
    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Collection'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets(
    'In-game Hint & Shuffle refill modals allow buying with coins and watching ad',
    (tester) async {
      BoardGenerator.runInIsolate = false;
      final dictRaw = File('assets/dictionary/words.txt').readAsStringSync();
      final levelsRaw = File('assets/levels/levels.json').readAsStringSync();
      final assets = GameAssets(
        dictionary: Dictionary.fromWordList(dictRaw),
        levels: LevelLoader.parseAndValidate(levelsRaw),
      );

      SharedPreferences.setMockInitialValues({
        'twistword_data_v1': '{"version":5,"progress":{"coins":120}}',
      });
      final prefs = await SharedPreferences.getInstance();
      final adService = FakeRewardedAdService()..forceReady(true);
      final network = FakeNetworkStatusService(initialOnline: true);
      final consent = FakeConsentService(canRequestAds: true);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          rewardedAdServiceProvider.overrideWithValue(adService),
          networkStatusServiceProvider.overrideWithValue(network),
          consentServiceProvider.overrideWithValue(consent),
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
          gameAssetsProvider.overrideWith((ref) => assets),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const GameScreen(levelId: 1),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Spend 3 free hints -> tap Ad +3 -> opens Out of Hints modal -> Buy +3 (50 Coins)
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Hint'));
        await tester.pump();
      }
      await tester.tap(find.text('Ad +3'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Out of Hints'), findsOneWidget);
      await tester.tap(find.text('Buy +3 (50 Coins)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(gameControllerProvider).hintsLeft, 3);
      expect(container.read(progressNotifierProvider).coins, 70);

      // Spend 2 shuffles -> tap Get +2 -> opens Out of Shuffles modal -> Buy +2 (40 Coins)
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Shuffle'));
        await tester.pump();
      }
      await tester.tap(find.text('Get +2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Out of Shuffles'), findsOneWidget);
      await tester.tap(find.text('Buy +2 (40 Coins)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(gameControllerProvider).shufflesLeft, 2);
      expect(container.read(progressNotifierProvider).coins, 30);
    },
  );
}
