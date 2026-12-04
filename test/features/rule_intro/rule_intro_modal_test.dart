import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/home/progress_notifier.dart';
import 'package:twistword/features/rule_intro/rule_demo.dart';
import 'package:twistword/features/rule_intro/rule_intro_modal.dart';

void main() {
  late Dictionary dict;

  setUpAll(() async {
    final raw = await File('assets/dictionary/words.txt').readAsString();
    dict = Dictionary.fromWordList(raw);
  });

  test('All 15 RuleDemoSpec examples satisfy/violate their real LevelRule', () {
    final specs = [
      const RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
      const RuleSpec(id: 'min_length', params: {'n': 4}),
      const RuleSpec(id: 'max_length', params: {'n': 4}),
      const RuleSpec(id: 'exact_length', params: {'n': 4}),
      const RuleSpec(id: 'min_vowels', params: {'n': 2}),
      const RuleSpec(id: 'max_vowels', params: {'n': 1}),
      const RuleSpec(id: 'must_contain', params: {'letter': 'R'}),
      const RuleSpec(id: 'starts_with', params: {'letter': 'S'}),
      const RuleSpec(id: 'ends_with', params: {'letter': 'E'}),
      const RuleSpec(id: 'no_repeat_letters'),
      const RuleSpec(id: 'double_letter'),
      const RuleSpec(id: 'downward_only'),
      const RuleSpec(id: 'rightward_only'),
      const RuleSpec(id: 'no_diagonal'),
      const RuleSpec(id: 'start_on_edge'),
    ];

    for (final s in specs) {
      final rule = RuleRegistry.fromSpec(s);
      final demo = RuleDemoSpec.forRule(rule, dict);
      expect(
        rule.isWordAllowed(demo.allowedWord),
        isTrue,
        reason: '${s.id} allowedWord ${demo.allowedWord} must pass',
      );
      if (rule is! DownwardOnlyRule &&
          rule is! RightwardOnlyRule &&
          rule is! NoDiagonalRule &&
          rule is! StartOnEdgeRule) {
        expect(
          rule.isWordAllowed(demo.disallowedWord),
          isFalse,
          reason: '${s.id} disallowedWord ${demo.disallowedWord} must fail',
        );
      }
    }
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(412, 915)]) {
      testWidgets(
        'RuleDemo plays a full loop without overflow in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final rule = RuleRegistry.fromSpec(
            const RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
          );
          final spec = RuleDemoSpec.forRule(rule, dict);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: Scaffold(
                body: Center(child: RuleDemo(spec: spec)),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump(const Duration(milliseconds: 2400));
          await tester.pump(const Duration(milliseconds: 1600));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets(
      'RuleIntroModal stepper handles new, mixed, and seen rules in $mode',
      (tester) async {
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
        await tester.pump();

        // Pre-mark no_letter:E as seen -> mixed rule set (only min_length:4 + combined shown)
        final container = ProviderScope.containerOf(
          tester.element(find.text('Open')),
        );
        await container
            .read(progressNotifierProvider.notifier)
            .markRuleIntroSeen('no_letter:E');

        await tester.tap(find.text('Open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('MIN LENGTH 4'), findsOneWidget);
        expect(find.text('Skip'), findsOneWidget);

        await tester.tap(find.text('Next'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('All Rules in This Level'), findsOneWidget);
        expect(find.text("GOT IT, LET'S PLAY"), findsOneWidget);

        await tester.tap(find.text("GOT IT, LET'S PLAY"));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Game 10'), findsOneWidget);
        expect(
          container.read(progressNotifierProvider).seenRuleIntros,
          containsAll(['no_letter:E', 'min_length:4']),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
