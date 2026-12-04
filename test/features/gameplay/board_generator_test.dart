import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/board_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/engine/selection_logic.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  late Dictionary dict;
  late List<LevelDef> levels;

  setUpAll(() async {
    final raw = await File('assets/dictionary/words.txt').readAsString();
    dict = Dictionary.fromWordList(raw);
    final levelsRaw = await File('assets/levels/levels.json').readAsString();
    levels = LevelLoader.parseAndValidate(levelsRaw);
  });

  test(
    'BoardGenerator is deterministic, plants K disjoint valid paths, and obeys caps',
    () {
      const level1 = LevelDef(
        id: 1,
        chapter: 1,
        goal: ScoreGoal(100),
        maxMoves: 8,
        seed: 8919,
      );

      final a = BoardGenerator.generate(level1, dict);
      final b = BoardGenerator.generate(level1, dict);
      expect(a.board, b.board);
      expect(a.plantedSolution, b.plantedSolution);
      expect(a.rngState, b.rngState);
      expect(a.plantedCount, greaterThanOrEqualTo(2));
      expect(a.plantedSolution.length, a.plantedCount);
      expect(a.star3MaxMoves, a.plantedCount);
      expect(a.star2MaxMoves, a.plantedCount + 1);
      expect(
        a.maxMoves,
        a.plantedCount + GameConfig.moveSlackForChapter(level1.chapter),
      );

      // Verify planted paths are disjoint, contiguous, and valid words.
      final used = <Position>{};
      var specials = 0;
      var rares = 0;
      for (final pw in a.plantedSolution) {
        expect(dict.contains(pw.word), isTrue);
        expect(pw.path.length, pw.word.length);
        for (var i = 0; i < pw.path.length; i++) {
          final p = pw.path[i];
          expect(used.add(p), isTrue, reason: 'Overlapping planted cell $p');
          expect(a.board.tileAt(p)?.letter, pw.word[i]);
          if (i > 0) {
            expect(p.isAdjacentTo(pw.path[i - 1], allowDiagonal: true), isTrue);
          }
        }
      }

      for (final row in a.board.cells) {
        for (final tile in row) {
          expect(tile, isNotNull);
          expect(tile!.struck, isFalse);
          if (tile.special) specials++;
          if (GameConfig.rareLetters.contains(tile.letter)) rares++;
        }
      }
      expect(specials, 0);
      expect(rares, lessThanOrEqualTo(GameConfig.maxRareLettersOnBoard));
    },
  );

  test('BoardGenerator respects no_letter cap and chapter 2 specials', () {
    const level11 = LevelDef(
      id: 11,
      chapter: 2,
      rules: [
        RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
      ],
      goal: ScoreGoal(120),
      maxMoves: 9,
      seed: 88109,
    );

    final gen = BoardGenerator.generate(level11, dict);
    var eCount = 0;
    var specials = 0;
    for (final row in gen.board.cells) {
      for (final tile in row) {
        if (tile!.letter == 'E') eCount++;
        if (tile.special) specials++;
      }
    }
    expect(eCount, lessThanOrEqualTo(2));
    expect(specials, lessThanOrEqualTo(GameConfig.maxInitialSpecials));
  });

  test('All levels in levels.json generate reachable planted boards', () {
    for (final lvl in levels) {
      final gen = BoardGenerator.generate(lvl, dict);
      final rules = RuleSet(RuleRegistry.fromSpecs(lvl.rules));
      for (final pw in gen.plantedSolution) {
        expect(dict.contains(pw.word), isTrue);
        expect(rules.isWordAllowed(pw.word), isTrue);
        expect(SelectionLogic.wordFromPath(pw.path, gen.board), pw.word);
      }
      final reach = BoardSolver.checkGoalReachable(
        board: gen.board,
        rules: rules,
        dictionary: dict,
        goal: lvl.goal,
        currentScore: 0,
        foundWords: const [],
        movesLeft: gen.maxMoves,
        plantedSolution: gen.plantedSolution,
      );
      expect(
        reach,
        isNot(ReachabilityResult.unreachable),
        reason: 'Level ${lvl.id} goal unreachable',
      );
    }
  });

  test('200 random seeds across rule combinations plant reachable boards', () {
    final ruleCombos = <List<RuleSpec>>[
      const [],
      const [
        RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
      ],
      const [
        RuleSpec(id: 'min_length', params: {'n': 4}),
      ],
      const [
        RuleSpec(id: 'exact_length', params: {'n': 4}),
      ],
      const [RuleSpec(id: 'downward_only')],
      const [RuleSpec(id: 'no_diagonal')],
      const [
        RuleSpec(id: 'min_vowels', params: {'n': 2}),
      ],
      const [
        RuleSpec(id: 'must_contain', params: {'letter': 'R'}),
      ],
      const [
        RuleSpec(id: 'no_diagonal'),
        RuleSpec(id: 'min_length', params: {'n': 4}),
      ],
      const [
        RuleSpec(id: 'downward_only'),
        RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
      ],
    ];

    for (var i = 0; i < 200; i++) {
      final rules = ruleCombos[i % ruleCombos.length];
      final lvl = LevelDef(
        id: i + 1,
        chapter: (i % 3) + 1,
        rules: rules,
        goal: i % 2 == 0 ? const WordsGoal(3) : const ScoreGoal(110),
        maxMoves: 8,
        seed: 1000 + i * 7919,
      );
      final gen = BoardGenerator.generate(lvl, dict);
      expect(gen.plantedSolution.length, greaterThanOrEqualTo(2));
      final ruleSet = RuleSet(RuleRegistry.fromSpecs(rules));
      final reach = BoardSolver.checkGoalReachable(
        board: gen.board,
        rules: ruleSet,
        dictionary: dict,
        goal: lvl.goal,
        currentScore: 0,
        foundWords: const [],
        movesLeft: gen.maxMoves,
        plantedSolution: gen.plantedSolution,
      );
      expect(reach, isNot(ReachabilityResult.unreachable));
    }
  });
}
