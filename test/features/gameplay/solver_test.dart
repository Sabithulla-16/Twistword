import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/models/models.dart';

Board _boardFromStrings(List<String> rows) {
  var id = 1;
  return Board(
    rows: rows.length,
    cols: rows.first.length,
    cells: [
      for (final r in rows)
        [for (var c = 0; c < r.length; c++) Tile(id: id++, letter: r[c])],
    ],
  );
}

void main() {
  test('BoardSolver finds known words and respects rules', () {
    final dict = Dictionary.fromWordList('star\ntree\nstone\nrate\n');
    final board = _boardFromStrings(['STAR', 'TONE', 'REED', 'WIND']);

    final all = BoardSolver.findAll(board, const RuleSet([]), dict);
    final words = all.map((e) => e.word).toSet();
    expect(words, containsAll(['STAR', 'TREE', 'STONE']));

    // Under NoLetter('E'), TREE and RATE are excluded
    final noE = BoardSolver.findAll(board, RuleSet([NoLetterRule('E')]), dict);
    expect(noE.map((e) => e.word).toSet(), {'STAR'});

    // Under DownwardOnly, STAR (horizontal) is excluded
    final down = BoardSolver.findAll(
      board,
      RuleSet([const DownwardOnlyRule()]),
      dict,
    );
    expect(down.map((e) => e.word).contains('STAR'), isFalse);
  });

  test('BoardSolver benchmark on 6x6 board with full dictionary', () async {
    final raw = await File('assets/dictionary/words.txt').readAsString();
    final dict = Dictionary.fromWordList(raw);
    final board = _boardFromStrings([
      'STARES',
      'TONING',
      'PLANET',
      'BRIGHT',
      'CLOUDS',
      'WINTER',
    ]);

    final sw = Stopwatch()..start();
    final results = BoardSolver.findAll(board, const RuleSet([]), dict);
    sw.stop();

    expect(results.length, greaterThan(20));
    expect(sw.elapsedMilliseconds, lessThan(500));
  });
}
