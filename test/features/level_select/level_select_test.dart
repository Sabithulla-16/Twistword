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
import 'package:twistword/features/level_select/level_select_screen.dart';

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(390, 844), Size(412, 915)]) {
      testWidgets(
        'LevelSelectScreen renders in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          final router = GoRouter(
            initialLocation: AppRoutes.levels,
            routes: [
              GoRoute(
                path: AppRoutes.levels,
                builder: (_, _) => const LevelSelectScreen(),
              ),
              GoRoute(
                path: '${AppRoutes.game}/:levelId',
                builder: (_, state) => Scaffold(
                  body: Text('Game ${state.pathParameters['levelId']}'),
                ),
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

          expect(find.text('Choose Your Level'), findsOneWidget);
          expect(find.text('Chapter 1: Word Beginnings'), findsOneWidget);
          expect(find.text('PLAY'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Locked level tap does not navigate
          await tester.tap(find.text('02'));
          await tester.pumpAndSettle();
          expect(find.text('Game 2'), findsNothing);

          // Unlocked level 1 navigates
          await tester.tap(find.text('01'));
          await tester.pumpAndSettle();
          expect(find.text('Game 1'), findsOneWidget);
        },
      );
    }
  }
}
