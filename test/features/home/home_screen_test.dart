import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/home/home_screen.dart';

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(390, 844), Size(412, 915)]) {
      testWidgets(
        'HomeScreen renders without overflow in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();

          final router = GoRouter(
            initialLocation: AppRoutes.home,
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (_, _) => const HomeScreen(),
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

          expect(find.text('Ready for a twist?'), findsOneWidget);
          expect(find.text('PLAY NOW'), findsOneWidget);
          expect(find.text('Coming Soon'), findsNothing);
          expect(find.text('Achievements'), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
