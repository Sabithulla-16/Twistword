import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/home/progress_notifier.dart';
import 'package:twistword/features/rule_intro/rule_intro_modal.dart';

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('RuleIntroModal renders combo rules and marks seen in $mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const level10 = LevelDef(
        id: 10,
        chapter: 1,
        introRuleId: 'combo_10',
        rules: [
          RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
          RuleSpec(id: 'min_length', params: {'n': 4}),
        ],
        goal: ScoreGoal(250),
        maxMoves: 9,
        seed: 80190,
      );

      final router = GoRouter(
        initialLocation: '/host',
        routes: [
          GoRoute(
            path: '/host',
            builder: (context, _) => Consumer(
              builder: (context, ref, _) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () =>
                        launchLevelWithRuleIntro(context, ref, level10),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '${AppRoutes.game}/:levelId',
            builder: (_, state) =>
                Scaffold(body: Text('Game ${state.pathParameters['levelId']}')),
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

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Rule Combo!'), findsOneWidget);
      expect(find.text('NO LETTER E'), findsOneWidget);
      expect(find.text('MIN LENGTH 4'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text("GOT IT, LET'S PLAY"));
      await tester.pumpAndSettle();

      expect(find.text('Game 10'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.text('Game 10')),
      );
      expect(
        container.read(progressNotifierProvider).seenRuleIntros,
        contains('combo_10'),
      );
    });
  }
}
