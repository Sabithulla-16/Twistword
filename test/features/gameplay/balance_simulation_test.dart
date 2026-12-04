import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/game_engine.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  test('Greedy bot balance simulation across all 30 levels', () async {
    final dictRaw = await File('assets/dictionary/words.txt').readAsString();
    final dict = Dictionary.fromWordList(dictRaw);
    final levelsRaw = await File('assets/levels/levels.json').readAsString();
    final levels = LevelLoader.parseAndValidate(levelsRaw);

    const seedsPerLevel = 5;
    final chapterWins = {1: 0, 2: 0, 3: 0};
    final chapterRuns = {1: 0, 2: 0, 3: 0};

    for (final level in levels) {
      var wins = 0;
      var totalMovesUsed = 0;

      for (var s = 0; s < seedsPerLevel; s++) {
        final variant = LevelDef(
          id: level.id,
          chapter: level.chapter,
          introRuleId: level.introRuleId,
          rules: level.rules,
          goal: level.goal,
          maxMoves: level.maxMoves,
          seed: level.seed + s * 101,
          gridSize: level.gridSize,
        );
        final engine = GameEngine(level: variant, dictionary: dict);

        while (engine.status == GameStatus.playing) {
          final best = BoardSolver.bestWordKeepingGoalReachable(
            board: engine.board,
            rules: engine.rules,
            dictionary: dict,
            goal: variant.goal,
            currentScore: engine.score,
            foundWords: engine.foundWords,
            movesLeft: engine.movesLeft,
          );
          if (best == null) {
            if (!engine.shuffle().success) break;
            continue;
          }
          engine.submit(best.path);
        }

        if (engine.status == GameStatus.completed) {
          wins++;
        }
        totalMovesUsed += engine.movesUsed;
      }

      chapterWins[level.chapter] = chapterWins[level.chapter]! + wins;
      chapterRuns[level.chapter] = chapterRuns[level.chapter]! + seedsPerLevel;

      final avgMoves = (totalMovesUsed / seedsPerLevel).toStringAsFixed(1);
      debugPrint(
        'L${level.id.toString().padLeft(2, '0')} (Ch${level.chapter}): '
        '$wins/$seedsPerLevel wins, avgMoves=$avgMoves',
      );
    }

    final ch1Rate = chapterWins[1]! / chapterRuns[1]!;
    final ch2Rate = chapterWins[2]! / chapterRuns[2]!;
    final ch3Rate = chapterWins[3]! / chapterRuns[3]!;
    debugPrint(
      'Chapter completion rates: Ch1=${(ch1Rate * 100).toStringAsFixed(1)}%, '
      'Ch2=${(ch2Rate * 100).toStringAsFixed(1)}%, '
      'Ch3=${(ch3Rate * 100).toStringAsFixed(1)}%',
    );

    expect(ch1Rate, greaterThanOrEqualTo(0.90));
    expect(ch2Rate, greaterThanOrEqualTo(0.80));
    expect(ch3Rate, greaterThanOrEqualTo(0.70));
  });
}
