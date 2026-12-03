import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/controller/game_assets.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/splash/splash_screen.dart';

GameAssets _fakeAssets() => GameAssets(
  dictionary: Dictionary.fromWordList('star\nstone\n'),
  levels: const [
    LevelDef(id: 1, chapter: 1, goal: ScoreGoal(100), maxMoves: 8, seed: 8919),
  ],
);

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(390, 844), Size(412, 915)]) {
      testWidgets(
        'SplashScreen renders in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          final router = GoRouter(
            initialLocation: AppRoutes.splash,
            routes: [
              GoRoute(
                path: AppRoutes.splash,
                builder: (_, _) => SplashScreen(
                  minDuration: Duration.zero,
                  assetLoaderOverride: () async => _fakeAssets(),
                ),
              ),
              GoRoute(
                path: AppRoutes.onboarding,
                builder: (_, _) => const Scaffold(body: Text('OnboardingDest')),
              ),
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const Scaffold(body: Text('HomeDest')),
              ),
            ],
          );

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
              child: MaterialApp.router(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: mode,
                routerConfig: router,
              ),
            ),
          );

          expect(find.text('TwistWord'), findsOneWidget);
          expect(find.text('Words. Rules. Twists.'), findsOneWidget);
          await tester.pumpAndSettle();
          expect(find.text('OnboardingDest'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'SplashScreen shows Retry on failure and routes Home if onboarded',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'twistword_data_v1': '{"version":1,"onboardingDone":true}',
      });
      final prefs = await SharedPreferences.getInstance();

      var shouldFail = true;
      final router = GoRouter(
        initialLocation: AppRoutes.splash,
        routes: [
          GoRoute(
            path: AppRoutes.splash,
            builder: (_, _) => SplashScreen(
              minDuration: Duration.zero,
              assetLoaderOverride: () async {
                if (shouldFail) throw Exception('boom');
                return _fakeAssets();
              },
            ),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('HomeDest')),
          ),
        ],
      );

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
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Retry'), findsOneWidget);
      shouldFail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('HomeDest'), findsOneWidget);
    },
  );
}
