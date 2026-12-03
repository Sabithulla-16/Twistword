import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/board_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  late Dictionary dict;

  setUpAll(() async {
    final raw = await File('assets/dictionary/words.txt').readAsString();
    dict = Dictionary.fromWordList(raw);
  });

  test(
    'BoardGenerator is deterministic and respects chapter specials & caps',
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
      expect(a.rngState, b.rngState);

      var specials = 0;
      var rares = 0;
      for (final row in a.board.cells) {
        for (final tile in row) {
          expect(tile, isNotNull);
          if (tile!.special) specials++;
          if (GameConfig.rareLetters.contains(tile.letter)) rares++;
        }
      }
      expect(specials, 0); // Chapter 1 has no specials
      expect(rares, lessThanOrEqualTo(GameConfig.maxRareLettersOnBoard));

      final words = BoardSolver.findAll(a.board, const RuleSet([]), dict);
      expect(words.length, greaterThanOrEqualTo(12));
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
}
