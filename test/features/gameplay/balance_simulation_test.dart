import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/game_engine.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  test('Greedy bot balance simulation across all 100 levels', () async {
    final dictRaw = await File('assets/dictionary/words.txt').readAsString();
    final dict = Dictionary.fromWordList(dictRaw);
    final levelsRaw = await File('assets/levels/levels.json').readAsString();
    final levels = LevelLoader.parseAndValidate(levelsRaw);

    const seedsPerLevel = 3;
    final chapterWins = {for (var c = 1; c <= 5; c++) c: 0};
    final chapterRuns = {for (var c = 1; c <= 5; c++) c: 0};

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

    final rates = {
      for (var c = 1; c <= 5; c++) c: chapterWins[c]! / chapterRuns[c]!,
    };
    debugPrint(
      'Chapter completion rates: '
      'Ch1=${(rates[1]! * 100).toStringAsFixed(1)}%, '
      'Ch2=${(rates[2]! * 100).toStringAsFixed(1)}%, '
      'Ch3=${(rates[3]! * 100).toStringAsFixed(1)}%, '
      'Ch4=${(rates[4]! * 100).toStringAsFixed(1)}%, '
      'Ch5=${(rates[5]! * 100).toStringAsFixed(1)}%',
    );

    expect(rates[1]!, greaterThanOrEqualTo(0.90));
    expect(rates[5]!, greaterThanOrEqualTo(0.70));
  });
}
