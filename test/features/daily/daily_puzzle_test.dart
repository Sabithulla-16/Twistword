import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/daily/daily_puzzle_generator.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';

int _boardHash(Board b) {
  final buf = StringBuffer();
  for (final row in b.cells) {
    for (final tile in row) {
      buf.write(tile?.letter ?? '_');
    }
  }
  return DailyPuzzleGenerator.fnv1a32(buf.toString());
}

void main() {
  late Dictionary dict;

  setUpAll(() async {
    final raw = await File('assets/dictionary/words.txt').readAsString();
    dict = Dictionary.fromWordList(raw);
  });

  test(
    '14 fixed dates produce deterministic boards and weekday difficulties',
    () {
      const fixedDates = [
        '2026-01-05', // Mon
        '2026-01-06', // Tue
        '2026-01-07', // Wed
        '2026-01-08', // Thu
        '2026-01-09', // Fri
        '2026-01-10', // Sat
        '2026-01-11', // Sun
        '2026-06-15',
        '2026-07-04',
        '2026-08-19',
        '2026-10-31',
        '2026-11-26',
        '2026-12-04',
        '2026-12-25',
      ];

      final hashes = <String, int>{};
      for (final d in fixedDates) {
        final p1 = DailyPuzzleGenerator.generateForDate(d, dict);
        final p2 = DailyPuzzleGenerator.generateForDate(d, dict);
        expect(p1.seed, p2.seed);
        expect(p1.boardHashCompatible(), isTrue);
        expect(p1.generatedBoard.board, p2.generatedBoard.board);
        expect(
          p1.generatedBoard.plantedSolution,
          p2.generatedBoard.plantedSolution,
        );
        hashes[d] = _boardHash(p1.generatedBoard.board);

        final weekday = DateTime.parse(d).weekday;
        if (weekday == DateTime.monday || weekday == DateTime.tuesday) {
          expect(p1.level.rules.length, 1);
        } else if (weekday == DateTime.wednesday ||
            weekday == DateTime.thursday) {
          expect(p1.level.rules.length, inInclusiveRange(1, 2));
        } else if (weekday == DateTime.friday || weekday == DateTime.saturday) {
          expect(p1.level.rules.length, 2);
        } else {
          expect(p1.level.rules.length, inInclusiveRange(2, 3));
          expect(p1.level.goal, isA<CombinedGoal>());
        }
      }
      expect(hashes.values.toSet().length, 14);
    },
  );

  test('365 consecutive dates all generate valid, satisfiable puzzles', () {
    final start = DateTime(2026, 1, 1);
    for (var i = 0; i < 365; i++) {
      final dt = start.add(Duration(days: i));
      final key = DailyPuzzleGenerator.dateKeyFor(dt);
      final puzzle = DailyPuzzleGenerator.generateForDate(key, dict);
      final ruleSet = RuleSet(RuleRegistry.fromSpecs(puzzle.level.rules));
      expect(
        ruleSet.isSatisfiable(dict),
        isTrue,
        reason: 'Unsatisfiable daily rules on $key',
      );
      expect(
        puzzle.generatedBoard.plantedSolution.length,
        greaterThanOrEqualTo(2),
        reason: 'Missing planted words on $key',
      );
    }
  });
}

extension on DailyPuzzle {
  bool boardHashCompatible() => generatedBoard.board.rows == 6;
}
