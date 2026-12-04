import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/dictionary/definition_repository.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/daily/daily_puzzle_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/rule_intro/rule_demo.dart';

void main() {
  late Dictionary dict;
  late DefinitionRepository defRepo;
  late List<LevelDef> levels;

  setUpAll(() async {
    final wordsRaw = await File('assets/dictionary/words.txt').readAsString();
    dict = Dictionary.fromWordList(wordsRaw);

    defRepo = DefinitionRepository();
    final twdBytes = await File('assets/dictionary/meanings.twd').readAsBytes();
    defRepo.loadFromBytes(twdBytes);

    final levelsRaw = await File('assets/levels/levels.json').readAsString();
    levels = LevelLoader.parseAndValidate(levelsRaw);

    final demosRaw = await File('assets/rule_demos/demos.json').readAsString();
    RuleDemoRegistry.loadFromJsonString(demosRaw);
  });

  void assertSpecValid(
    RuleDemoSpec spec, {
    required List<LevelRule> rules,
    required String label,
  }) {
    expect(dict.contains(spec.allowedWord), isTrue, reason: '$label allowed');
    expect(
      dict.contains(spec.disallowedWord),
      isTrue,
      reason: '$label disallowed',
    );
    expect(
      defRepo.hasDefinition(spec.allowedWord),
      isTrue,
      reason: '$label allowed has def',
    );
    expect(
      defRepo.hasDefinition(spec.disallowedWord),
      isTrue,
      reason: '$label disallowed has def',
    );

    // Paths must be contiguous, non-repeating, and spell the exact words.
    for (final (path, word, tag) in [
      (spec.allowedPath, spec.allowedWord, 'allowed'),
      (spec.disallowedPath, spec.disallowedWord, 'disallowed'),
    ]) {
      expect(path.length, word.length, reason: '$label $tag length');
      final seen = <Position>{};
      final spelled = StringBuffer();
      for (var i = 0; i < path.length; i++) {
        final p = path[i];
        expect(seen.add(p), isTrue, reason: '$label $tag unique pos');
        if (i > 0) {
          expect(
            path[i - 1].isAdjacentTo(p, allowDiagonal: true),
            isTrue,
            reason: '$label $tag contiguous step $i',
          );
        }
        spelled.write(spec.grid[p.row][p.col]);
      }
      expect(spelled.toString(), word, reason: '$label $tag spelling');
    }

    // Every non-empty tile must belong to at least one demo word (no orphans).
    final covered = <Position>{...spec.allowedPath, ...spec.disallowedPath};
    for (var r = 0; r < spec.grid.length; r++) {
      for (var c = 0; c < spec.grid[r].length; c++) {
        final ch = spec.grid[r][c];
        if (ch.isNotEmpty) {
          expect(
            covered.contains(Position(r, c)),
            isTrue,
            reason: '$label orphan tile "$ch" at ($r,$c)',
          );
        }
      }
    }

    // Rule compliance check.
    final ruleSet = RuleSet(rules);
    final board = Board(
      rows: 4,
      cols: 4,
      cells: [
        for (var r = 0; r < 4; r++)
          [
            for (var c = 0; c < 4; c++)
              Tile(
                id: r * 4 + c + 1,
                letter: spec.grid[r][c].isEmpty ? 'X' : spec.grid[r][c],
              ),
          ],
      ],
    );
    bool checkPathAllowed(List<Position> path) {
      for (var i = 0; i < path.length; i++) {
        if (i > 0 &&
            !path[i - 1].isAdjacentTo(
              path[i],
              allowDiagonal: ruleSet.allowDiagonals,
            )) {
          return false;
        }
        if (!ruleSet.canExtend(path.sublist(0, i), path[i], board)) {
          return false;
        }
      }
      return true;
    }

    expect(
      ruleSet.isWordAllowed(spec.allowedWord),
      isTrue,
      reason: '$label allowedWord passes rules',
    );
    expect(
      checkPathAllowed(spec.allowedPath),
      isTrue,
      reason: '$label allowedPath passes path rules',
    );

    final isPathOnly =
        rules.length == 1 &&
        (rules.first is DownwardOnlyRule ||
            rules.first is RightwardOnlyRule ||
            rules.first is NoDiagonalRule ||
            rules.first is StartOnEdgeRule);
    if (isPathOnly) {
      expect(
        checkPathAllowed(spec.disallowedPath),
        isFalse,
        reason: '$label disallowedPath breaks path rule',
      );
    } else if (rules.length == 1) {
      expect(
        rules.first.isWordAllowed(spec.disallowedWord),
        isFalse,
        reason: '$label disallowedWord breaks rule',
      );
    } else {
      final violated = [
        for (final r in rules)
          if (!r.isWordAllowed(spec.disallowedWord)) r,
      ];
      final pathBroken = !checkPathAllowed(spec.disallowedPath);
      expect(
        violated.length == 1 || pathBroken,
        isTrue,
        reason: '$label combo disallowed should break exactly 1 rule or path',
      );
    }
  }

  test(
    'every rule+param in levels.json and daily pool has a valid curated demo',
    () {
      final checkedSingle = <String>{};
      final checkedCombos = <String>{};

      for (final level in levels) {
        final rules = RuleRegistry.fromSpecs(level.rules);
        for (final r in rules) {
          if (checkedSingle.add(r.introKey)) {
            final spec = RuleDemoRegistry.singleFor(r.introKey);
            expect(
              spec,
              isNotNull,
              reason: 'Missing single demo for ${r.introKey}',
            );
            assertSpecValid(spec!, rules: [r], label: 'single:${r.introKey}');
          }
        }
        if (rules.length > 1) {
          final cKey = RuleDemoRegistry.comboKey(rules);
          if (checkedCombos.add(cKey)) {
            final spec = RuleDemoRegistry.comboFor(rules);
            expect(spec, isNotNull, reason: 'Missing combo demo for $cKey');
            assertSpecValid(spec!, rules: rules, label: 'combo:$cKey');
          }
        }
      }

      // Check daily puzzles across a sample month (all weekdays).
      for (var day = 1; day <= 31; day++) {
        final dateKey = '2026-12-${day.toString().padLeft(2, '0')}';
        final daily = DailyPuzzleGenerator.levelForDate(dateKey, dict);
        for (final r in RuleRegistry.fromSpecs(daily.rules)) {
          if (checkedSingle.add(r.introKey)) {
            final spec = RuleDemoRegistry.singleFor(r.introKey);
            expect(
              spec,
              isNotNull,
              reason: 'Missing daily demo for ${r.introKey}',
            );
            assertSpecValid(spec!, rules: [r], label: 'daily:${r.introKey}');
          }
        }
      }
    },
  );

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('RuleDemo plays full animation loop without overflow ($mode)', (
      tester,
    ) async {
      final spec = RuleDemoSpec.forRule(NoLetterRule('E'), dict);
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
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1800));
      await tester.pump(const Duration(milliseconds: 2200));
      await tester.pump(const Duration(milliseconds: 1000));
      expect(tester.takeException(), isNull);
    });
  }
}
