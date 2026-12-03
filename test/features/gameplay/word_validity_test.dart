import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/engine/word_validity.dart';
import 'package:twistword/features/gameplay/models/models.dart';

Board _boardFromRows(List<String> rows) {
  var id = 1;
  return Board(
    rows: rows.length,
    cols: rows.first.length,
    cells: [
      for (final r in rows)
        [for (final ch in r.split('')) Tile(id: id++, letter: ch)],
    ],
  );
}

void main() {
  final dict = Dictionary.fromWordList('CAT\nCATS\nSTAR\nSTONE\nZZZ');

  test('WordValidityEvaluator produces all live validity states', () {
    final board = _boardFromRows([
      'CATSXX',
      'ZXXXXX',
      'XXXXXX',
      'XXXXXX',
      'XXXXXX',
      'XXXXXX',
    ]);
    const rules = RuleSet([]);

    expect(
      WordValidityEvaluator.evaluate(
        path: const [],
        board: board,
        rules: rules,
        dictionary: dict,
        foundWords: const [],
      ).status,
      WordValidityStatus.empty,
    );

    // 2 letters valid prefix -> tooShort
    expect(
      WordValidityEvaluator.evaluate(
        path: const [Position(0, 0), Position(0, 1)],
        board: board,
        rules: rules,
        dictionary: dict,
        foundWords: const [],
      ).status,
      WordValidityStatus.tooShort,
    );

    // Complete valid word CAT -> valid with positive score
    final catRes = WordValidityEvaluator.evaluate(
      path: const [Position(0, 0), Position(0, 1), Position(0, 2)],
      board: board,
      rules: rules,
      dictionary: dict,
      foundWords: const [],
    );
    expect(catRes.status, WordValidityStatus.valid);
    expect(catRes.potentialScore, greaterThan(0));
    expect(catRes.isSubmitEnabled, isTrue);

    // Already found -> alreadyFound
    final dupRes = WordValidityEvaluator.evaluate(
      path: const [Position(0, 0), Position(0, 1), Position(0, 2)],
      board: board,
      rules: rules,
      dictionary: dict,
      foundWords: const ['CAT'],
    );
    expect(dupRes.status, WordValidityStatus.alreadyFound);
    expect(dupRes.isSubmitEnabled, isFalse);

    // Dead end: CX -> no word starts with CX
    expect(
      WordValidityEvaluator.evaluate(
        path: const [Position(0, 0), Position(1, 1)],
        board: board,
        rules: rules,
        dictionary: dict,
        foundWords: const [],
      ).status,
      WordValidityStatus.deadEnd,
    );
  });

  test('WordValidityEvaluator handles neutral continuation and ruleBroken', () {
    final board = _boardFromRows([
      'STARXX',
      'OXXXXX',
      'NXXXXX',
      'EXXXXX',
      'XXXXXX',
      'XXXXXX',
    ]);

    // MinLengthRule(4): STA is not a word, has valid extension -> neutral
    final min4Rules = RuleSet([const MinLengthRule(4)]);
    expect(
      WordValidityEvaluator.evaluate(
        path: const [Position(0, 0), Position(0, 1), Position(0, 2)],
        board: board,
        rules: min4Rules,
        dictionary: dict,
        foundWords: const [],
      ).status,
      WordValidityStatus.neutral,
    );

    // NoLetterRule('A'): STA breaks rule immediately -> ruleBroken
    final noARules = RuleSet([NoLetterRule('A')]);
    final broken = WordValidityEvaluator.evaluate(
      path: const [Position(0, 0), Position(0, 1), Position(0, 2)],
      board: board,
      rules: noARules,
      dictionary: dict,
      foundWords: const [],
    );
    expect(broken.status, WordValidityStatus.ruleBroken);
    expect(broken.violatedRuleTitle, 'NO LETTER A');
  });
}
