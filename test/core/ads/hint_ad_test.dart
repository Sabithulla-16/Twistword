import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/ads/ad_config.dart';
import 'package:twistword/core/ads/consent_service.dart';
import 'package:twistword/core/ads/hint_ad_controller.dart';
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
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/gameplay/screens/game_screen.dart';
import 'package:twistword/features/gameplay/widgets/game_action_row.dart';
import 'package:twistword/features/settings/settings_screen.dart';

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

  group('AdConfig', () {
    test('debug/profile always uses official test ID even if live ID set', () {
      const cfg = AdConfig(
        isReleaseMode: false,
        liveRewardedAndroidId: 'ca-app-pub-1234567890123456/9999999999',
      );
      expect(cfg.isRewardedEnabled, isTrue);
      expect(cfg.rewardedAdUnitId, AdConfig.testRewardedAndroidId);
    });

    test('release with empty live ID disables ads', () {
      const cfg = AdConfig(isReleaseMode: true, liveRewardedAndroidId: '');
      expect(cfg.isRewardedEnabled, isFalse);
      expect(cfg.rewardedAdUnitId, isNull);
    });

    test('release with configured live ID resolves live ID', () {
      const liveId = 'ca-app-pub-1234567890123456/9999999999';
      const cfg = AdConfig(isReleaseMode: true, liveRewardedAndroidId: liveId);
      expect(cfg.isRewardedEnabled, isTrue);
      expect(cfg.rewardedAdUnitId, liveId);
    });

    test('parses comma-separated testDeviceIds', () {
      const cfg = AdConfig(rawTestDeviceIds: ' AAA , BBB ,, CCC ');
      expect(cfg.testDeviceIds, ['AAA', 'BBB', 'CCC']);
    });

    test('no live AdMob IDs are hardcoded anywhere in lib/android/assets', () {
      final pattern = RegExp(r'ca-app-pub-(\d{16})[~/](\d{10})');
      const allowedPubId = '3940256099942544';
      for (final root in ['lib', 'android', 'assets']) {
        final dir = Directory(root);
        if (!dir.existsSync()) continue;
        for (final entity in dir.listSync(recursive: true)) {
          if (entity is! File) continue;
          if (!entity.path.endsWith('.dart') &&
              !entity.path.endsWith('.xml') &&
              !entity.path.endsWith('.kts') &&
              !entity.path.endsWith('.properties') &&
              !entity.path.endsWith('.txt') &&
              !entity.path.endsWith('.json')) {
            continue;
          }
          final content = entity.readAsStringSync();
          for (final match in pattern.allMatches(content)) {
            expect(
              match.group(1),
              allowedPubId,
              reason: 'Unexpected live AdMob ID found in ${entity.path}',
            );
          }
        }
      }
    });
  });

  group('HintAdController state machine', () {
    Future<ProviderContainer> createContainer({
      required FakeRewardedAdService adService,
      required FakeNetworkStatusService networkService,
      required FakeConsentService consentService,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          rewardedAdServiceProvider.overrideWithValue(adService),
          networkStatusServiceProvider.overrideWithValue(networkService),
          consentServiceProvider.overrideWithValue(consentService),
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
      return container;
    }

    test(
      'covers all state-machine rows, transitions, cap & persistence',
      () async {
        final adService = FakeRewardedAdService();
        final network = FakeNetworkStatusService(initialOnline: true);
        final consent = FakeConsentService(canRequestAds: true);
        final container = await createContainer(
          adService: adService,
          networkService: network,
          consentService: consent,
        );
        addTearDown(container.dispose);

        final gameCtrl = container.read(gameControllerProvider.notifier);
        final adCtrl = container.read(hintAdControllerProvider.notifier);
        await gameCtrl.startLevel(1);

        expect(container.read(gameControllerProvider).hintsLeft, 3);
        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.hasHints,
        );

        // Spend all 3 free hints.
        for (var i = 0; i < 3; i++) {
          await adCtrl.handleHintTap(
            onUseNormalHint: gameCtrl.hint,
            onGrantAdRefill: gameCtrl.grantAdHintRefill,
          );
        }
        expect(container.read(gameControllerProvider).hintsLeft, 0);
        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.adReady,
        );
        expect(
          container.read(hintAdControllerProvider).showFirstTimeTooltip,
          isTrue,
        );

        // Early dismissal grants nothing.
        adService.nextShowOutcome = RewardedAdOutcome.dismissedEarly;
        adService.forceReady(true);
        await adCtrl.handleHintTap(
          onUseNormalHint: gameCtrl.hint,
          onGrantAdRefill: gameCtrl.grantAdHintRefill,
        );
        expect(container.read(gameControllerProvider).hintsLeft, 0);
        expect(
          container.read(hintAdControllerProvider).feedbackMessage,
          'Watch the full ad to earn hints.',
        );

        // Offline shows snackbar and sets offline state; returning online preloads.
        network.setOnline(false);
        await Future<void>.delayed(Duration.zero);
        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.offline,
        );
        await adCtrl.handleHintTap(
          onUseNormalHint: gameCtrl.hint,
          onGrantAdRefill: gameCtrl.grantAdHintRefill,
        );
        expect(
          container.read(hintAdControllerProvider).feedbackMessage,
          'No internet connection. Connect to watch a short ad for more hints.',
        );
        expect(container.read(gameControllerProvider).hintsLeft, 0);

        network.setOnline(true);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(adService.isReady, isTrue);
        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.adReady,
        );

        // Load failure then retry on tap.
        adService.forceReady(false);
        adService.nextLoadSucceeds = false;
        await adCtrl.handleHintTap(
          onUseNormalHint: gameCtrl.hint,
          onGrantAdRefill: gameCtrl.grantAdHintRefill,
        );
        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.loadFailedRetry,
        );
        expect(
          container.read(hintAdControllerProvider).feedbackMessage,
          "Ad isn't ready yet. Please try again in a moment.",
        );
        expect(container.read(gameControllerProvider).hintsLeft, 0);

        // Next tap succeeds and grants exactly +3 hints once.
        adService.nextLoadSucceeds = true;
        adService.nextShowOutcome = RewardedAdOutcome.rewarded;
        await adCtrl.handleHintTap(
          onUseNormalHint: gameCtrl.hint,
          onGrantAdRefill: gameCtrl.grantAdHintRefill,
        );
        expect(container.read(gameControllerProvider).hintsLeft, 3);
        expect(container.read(hintAdControllerProvider).adRefillsUsed, 1);
        expect(
          container.read(hintAdControllerProvider).justGrantedHints,
          isTrue,
        );
        expect(
          container
              .read(progressRepositoryProvider)
              .loadProgress()
              .stats
              .adsWatched,
          1,
        );

        // Persistence check: saved snapshot has hintsLeft=3 and adRefillsUsed=1.
        final saved = container
            .read(gameSaveRepositoryProvider)
            .loadActiveSave();
        expect(saved, isNotNull);
        expect(saved!.snapshot['hintsLeft'], 3);
        expect(saved.snapshot['adRefillsUsed'], 1);

        // Exhaust remaining 2 refills to hit maxAdRefillsPerLevel (3).
        Future<void> spendAllHints() async {
          while (container.read(gameControllerProvider).hintsLeft > 0) {
            gameCtrl.hint();
            final st = container.read(gameControllerProvider);
            if (st.hintsLeft > 0 && st.hintPath.isNotEmpty) {
              // Diverge selection & clear to reset cached hint target so the
              // next hint tap consumes another charge without completing level.
              final otherRow = (st.hintPath.first.row + 1) % 6;
              gameCtrl.selectTile(Position(otherRow, 0));
              gameCtrl.clearSelection();
            }
          }
        }

        for (var refill = 0; refill < 2; refill++) {
          await spendAllHints();
          adService.forceReady(true);
          await adCtrl.handleHintTap(
            onUseNormalHint: gameCtrl.hint,
            onGrantAdRefill: gameCtrl.grantAdHintRefill,
          );
        }
        await spendAllHints();
        expect(container.read(gameControllerProvider).hintsLeft, 0);
        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.refillCapReached,
        );
        await adCtrl.handleHintTap(
          onUseNormalHint: gameCtrl.hint,
          onGrantAdRefill: gameCtrl.grantAdHintRefill,
        );
        expect(
          container.read(hintAdControllerProvider).feedbackMessage,
          "You've used all hint refills for this level.",
        );
      },
    );

    test(
      'adsDisabled state shows unavailable message and grants nothing',
      () async {
        final adService = FakeRewardedAdService(adsDisabled: true);
        final network = FakeNetworkStatusService(initialOnline: true);
        final consent = FakeConsentService(canRequestAds: true);
        final container = await createContainer(
          adService: adService,
          networkService: network,
          consentService: consent,
        );
        addTearDown(container.dispose);

        final gameCtrl = container.read(gameControllerProvider.notifier);
        final adCtrl = container.read(hintAdControllerProvider.notifier);
        await gameCtrl.startLevel(1);
        for (var i = 0; i < 3; i++) {
          gameCtrl.hint();
        }

        expect(
          container.read(hintAdControllerProvider).visualState,
          HintButtonVisualState.adsDisabled,
        );
        await adCtrl.handleHintTap(
          onUseNormalHint: gameCtrl.hint,
          onGrantAdRefill: gameCtrl.grantAdHintRefill,
        );
        expect(
          container.read(hintAdControllerProvider).feedbackMessage,
          'Hint refills are unavailable right now.',
        );
        expect(container.read(gameControllerProvider).hintsLeft, 0);
      },
    );

    test('daily mode shares 3-hint and rewarded-ad refill flow', () async {
      final adService = FakeRewardedAdService()..forceReady(true);
      final network = FakeNetworkStatusService(initialOnline: true);
      final consent = FakeConsentService(canRequestAds: true);
      final container = await createContainer(
        adService: adService,
        networkService: network,
        consentService: consent,
      );
      addTearDown(container.dispose);

      final gameCtrl = container.read(gameControllerProvider.notifier);
      final adCtrl = container.read(hintAdControllerProvider.notifier);
      await gameCtrl.startDaily('2026-12-04');
      expect(container.read(gameControllerProvider).hintsLeft, 3);
      for (var i = 0; i < 3; i++) {
        gameCtrl.hint();
      }
      expect(container.read(gameControllerProvider).hintsLeft, 0);
      await adCtrl.handleHintTap(
        onUseNormalHint: gameCtrl.hint,
        onGrantAdRefill: gameCtrl.grantAdHintRefill,
      );
      expect(
        container.read(gameControllerProvider).hintsLeft,
        GameConfig.hintsPerRewardedAd,
      );
    });
  });

  group('HintButton widget & GameScreen lifecycle', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'GameActionRow renders all states without overflow at 360x640 ($mode)',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          for (final visualState in HintButtonVisualState.values) {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: mode,
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(12),
                    child: GameActionRow(
                      hintsLeft: visualState == HintButtonVisualState.hasHints
                          ? 3
                          : 0,
                      shufflesLeft: 2,
                      undosLeft: 3,
                      canUndo: false,
                      locked: false,
                      hintVisualState: visualState,
                      showAdTooltip:
                          visualState == HintButtonVisualState.adReady,
                      onHint: () {},
                      onShuffle: () {},
                      onUndo: () {},
                    ),
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull);
          }

          // Also verify "+3 hints" animation state renders cleanly.
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(12),
                  child: GameActionRow(
                    hintsLeft: 3,
                    shufflesLeft: 2,
                    undosLeft: 3,
                    canUndo: false,
                    locked: false,
                    justGrantedHints: true,
                    onHint: () {},
                    onShuffle: () {},
                    onUndo: () {},
                  ),
                ),
              ),
            ),
          );
          expect(find.text('+3 hints'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'GameScreen shows offline snackbar and suppresses PauseModal while adShowing',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final adService = FakeRewardedAdService();
        final network = FakeNetworkStatusService(initialOnline: false);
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

        // Spend 3 hints -> transitions to offline ad icon.
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.text('Hint'));
          await tester.pump();
        }
        expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);

        // Tap while offline -> opens Out of Hints modal -> Watch Ad shows snackbar.
        await tester.tap(find.text('Ad +3'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Watch Ad (+3 Hints)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text(
            'No internet connection. Connect to watch a short ad for more hints.',
          ),
          findsOneWidget,
        );

        // While adShowing is true, simulated paused lifecycle must NOT open PauseModal.
        container.read(hintAdControllerProvider.notifier).state = container
            .read(hintAdControllerProvider)
            .copyWith(adShowing: true);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(find.text('Game Paused'), findsNothing);
      },
    );

    testWidgets('SettingsScreen shows Ad privacy choices only when required', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final consentRequired = FakeConsentService(
        isPrivacyOptionsRequired: true,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            consentServiceProvider.overrideWithValue(consentRequired),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SettingsScreen(standalone: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ad privacy choices'), findsOneWidget);
      await tester.tap(find.text('Ad privacy choices'));
      await tester.pump();
      expect(consentRequired.privacyFormCalls, 1);

      final consentNotRequired = FakeConsentService(
        isPrivacyOptionsRequired: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            consentServiceProvider.overrideWithValue(consentNotRequired),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SettingsScreen(standalone: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ad privacy choices'), findsNothing);
    });
  });
}
