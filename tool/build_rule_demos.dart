import 'dart:convert';
import 'dart:io';

import 'package:twistword/features/daily/daily_puzzle_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';
import 'package:twistword/features/rule_intro/rule_demo_spec.dart';

/// Generates `assets/rule_demos/demos.json` containing curated mini-grid
/// demonstrations for every single rule+param and multi-rule combination used
/// in `assets/levels/levels.json` and [DailyPuzzleGenerator].
///
/// Usage:
///   dart run tool/build_rule_demos.dart
void main() {
  final root = Directory.current;
  final wordsRaw = File(
    '${root.path}/assets/dictionary/words.txt',
  ).readAsStringSync();
  final levelsRaw = File(
    '${root.path}/assets/levels/levels.json',
  ).readAsStringSync();

  final dictionary = Dictionary.fromWordList(wordsRaw);
  final levels = LevelLoader.parseAndValidate(levelsRaw);

  final singleRules = <String, LevelRule>{};
  final comboRules = <String, List<LevelRule>>{};

  void registerRule(LevelRule r) {
    singleRules.putIfAbsent(r.introKey, () => r);
  }

  // 1. Collect all rules & combos from all 75 levels.
  for (final level in levels) {
    final parsed = RuleRegistry.fromSpecs(level.rules);
    for (final r in parsed) {
      registerRule(r);
    }
    if (parsed.length > 1) {
      final key = RuleDemoRegistry.comboKey(parsed);
      comboRules.putIfAbsent(key, () => parsed);
    }
  }

  // 2. Collect all rules from the Daily Challenge pool.
  for (var day = 1; day <= 31; day++) {
    final dateKey = '2026-12-${day.toString().padLeft(2, '0')}';
    final dailyLevel = DailyPuzzleGenerator.levelForDate(dateKey, dictionary);
    for (final r in RuleRegistry.fromSpecs(dailyLevel.rules)) {
      registerRule(r);
    }
  }

  // Also ensure every rule in DailyPuzzleGenerator's single pool is included.
  for (final spec in [
    const RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
    const RuleSpec(id: 'no_letter', params: {'letter': 'A'}),
    const RuleSpec(id: 'min_length', params: {'n': 4}),
    const RuleSpec(id: 'max_length', params: {'n': 4}),
    const RuleSpec(id: 'exact_length', params: {'n': 4}),
    const RuleSpec(id: 'min_vowels', params: {'n': 2}),
    const RuleSpec(id: 'max_vowels', params: {'n': 1}),
    const RuleSpec(id: 'must_contain', params: {'letter': 'R'}),
    const RuleSpec(id: 'must_contain', params: {'letter': 'S'}),
    const RuleSpec(id: 'starts_with', params: {'letter': 'S'}),
    const RuleSpec(id: 'ends_with', params: {'letter': 'E'}),
    const RuleSpec(id: 'no_repeat_letters'),
    const RuleSpec(id: 'double_letter'),
    const RuleSpec(id: 'downward_only'),
    const RuleSpec(id: 'rightward_only'),
    const RuleSpec(id: 'no_diagonal'),
    const RuleSpec(id: 'start_on_edge'),
  ]) {
    registerRule(RuleRegistry.fromSpec(spec));
  }

  final singleJson = <String, dynamic>{};
  for (final key in singleRules.keys.toList()..sort()) {
    final spec = RuleDemoSpec.buildForRule(singleRules[key]!, dictionary);
    _assertValidDemo(spec, dictionary, label: 'single:$key');
    singleJson[key] = spec.toJson();
  }

  final combosJson = <String, dynamic>{};
  for (final key in comboRules.keys.toList()..sort()) {
    final spec = RuleDemoSpec.buildForRuleSet(comboRules[key]!, dictionary);
    _assertValidDemo(spec, dictionary, label: 'combo:$key');
    combosJson[key] = spec.toJson();
  }

  final outDir = Directory('${root.path}/assets/rule_demos')
    ..createSync(recursive: true);
  final outFile = File('${outDir.path}/demos.json');
  outFile.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({'single': singleJson, 'combos': combosJson})}\n',
  );

  stdout.writeln(
    'Generated ${outFile.path}: '
    '${singleJson.length} single demos, ${combosJson.length} combo demos.',
  );
}

void _assertValidDemo(
  RuleDemoSpec spec,
  Dictionary dict, {
  required String label,
}) {
  if (!dict.contains(spec.allowedWord)) {
    throw StateError('$label: allowedWord "${spec.allowedWord}" not in dict');
  }
  if (!dict.contains(spec.disallowedWord)) {
    throw StateError(
      '$label: disallowedWord "${spec.disallowedWord}" not in dict',
    );
  }
  final covered = <Position>{...spec.allowedPath, ...spec.disallowedPath};
  for (var r = 0; r < spec.grid.length; r++) {
    for (var c = 0; c < spec.grid[r].length; c++) {
      final ch = spec.grid[r][c];
      if (ch.isNotEmpty && !covered.contains(Position(r, c))) {
        throw StateError(
          '$label: orphan tile "$ch" at ($r,$c) not part of any demo word',
        );
      }
    }
  }
}
