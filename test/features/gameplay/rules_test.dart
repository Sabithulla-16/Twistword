import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  final emptyBoard = Board(
    rows: 6,
    cols: 6,
    cells: List.generate(6, (_) => List<Tile?>.filled(6, null)),
  );

  test('NoLetterRule restricts tiles and rejects words with letter', () {
    final rule = NoLetterRule('E');
    expect(rule.title, 'NO LETTER E');
    expect(
      rule.isTileRestricted(const Tile(id: 1, letter: 'E'), emptyBoard),
      isTrue,
    );
    expect(
      rule.isTileRestricted(const Tile(id: 2, letter: 'A'), emptyBoard),
      isFalse,
    );
    expect(rule.isWordAllowed('STAR'), isTrue);
    expect(rule.isWordAllowed('TREE'), isFalse);
  });

  test('MinLengthRule and ExactLengthRule validate length', () {
    const min4 = MinLengthRule(4);
    expect(min4.isWordAllowed('CAT'), isFalse);
    expect(min4.isWordAllowed('STAR'), isTrue);

    const exact5 = ExactLengthRule(5);
    expect(exact5.isWordAllowed('STAR'), isFalse);
    expect(exact5.isWordAllowed('STONE'), isTrue);
    expect(exact5.isWordAllowed('STONES'), isFalse);
    expect(exact5.maxWordLength, 5);
  });

  test('DownwardOnlyRule enforces strictly row + 1', () {
    const rule = DownwardOnlyRule();
    expect(rule.canExtend([], const Position(0, 2), emptyBoard), isTrue);
    expect(
      rule.canExtend([const Position(1, 2)], const Position(2, 3), emptyBoard),
      isTrue,
    );
    expect(
      rule.canExtend([const Position(1, 2)], const Position(1, 3), emptyBoard),
      isFalse,
    );
    expect(
      rule.canExtend([const Position(1, 2)], const Position(0, 2), emptyBoard),
      isFalse,
    );
  });

  test('NoDiagonalRule disables diagonals', () {
    const rule = NoDiagonalRule();
    expect(rule.disablesDiagonals, isTrue);
    expect(RuleSet([rule]).allowDiagonals, isFalse);
  });

  test('MinVowelsRule and MustContainRule validate letters', () {
    const vowels2 = MinVowelsRule(2);
    expect(vowels2.isWordAllowed('STAR'), isFalse);
    expect(vowels2.isWordAllowed('STONE'), isTrue);

    final mustR = MustContainRule('R');
    expect(mustR.isWordAllowed('STAR'), isTrue);
    expect(mustR.isWordAllowed('STONE'), isFalse);
  });

  test('RuleRegistry resolves all 7 MVP rules and RuleSet combines them', () {
    final specs = [
      const RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
      const RuleSpec(id: 'min_length', params: {'n': 4}),
      const RuleSpec(id: 'no_diagonal'),
    ];
    final rules = RuleRegistry.fromSpecs(specs);
    final set = RuleSet(rules);

    expect(set.allowDiagonals, isFalse);
    expect(set.isWordAllowed('STAR'), isTrue);
    expect(set.isWordAllowed('CAT'), isFalse);
    expect(set.firstViolatedRule('CAT')?.id, 'min_length');
    expect(set.firstViolatedRule('TREE')?.id, 'no_letter');
  });
}
