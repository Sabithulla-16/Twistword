import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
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

  test('MinLengthRule, MaxLengthRule, and ExactLengthRule validate length', () {
    const min4 = MinLengthRule(4);
    expect(min4.isWordAllowed('CAT'), isFalse);
    expect(min4.isWordAllowed('STAR'), isTrue);

    const max4 = MaxLengthRule(4);
    expect(max4.isWordAllowed('STAR'), isTrue);
    expect(max4.isWordAllowed('STONE'), isFalse);
    expect(max4.maxWordLength, 4);

    const exact5 = ExactLengthRule(5);
    expect(exact5.isWordAllowed('STAR'), isFalse);
    expect(exact5.isWordAllowed('STONE'), isTrue);
    expect(exact5.isWordAllowed('STONES'), isFalse);
    expect(exact5.maxWordLength, 5);
  });

  test('DownwardOnlyRule and RightwardOnlyRule enforce strict directions', () {
    const down = DownwardOnlyRule();
    expect(down.canExtend([], const Position(0, 2), emptyBoard), isTrue);
    expect(
      down.canExtend([const Position(1, 2)], const Position(2, 3), emptyBoard),
      isTrue,
    );
    expect(
      down.canExtend([const Position(1, 2)], const Position(1, 3), emptyBoard),
      isFalse,
    );
    expect(
      down.canExtend([const Position(1, 2)], const Position(0, 2), emptyBoard),
      isFalse,
    );

    const right = RightwardOnlyRule();
    expect(right.canExtend([], const Position(0, 0), emptyBoard), isTrue);
    expect(
      right.canExtend([const Position(1, 2)], const Position(2, 3), emptyBoard),
      isTrue,
    );
    expect(
      right.canExtend([const Position(1, 2)], const Position(2, 2), emptyBoard),
      isFalse,
    );
    expect(
      right.canExtend([const Position(1, 2)], const Position(1, 1), emptyBoard),
      isFalse,
    );
  });

  test('NoDiagonalRule and StartOnEdgeRule validate paths', () {
    const noDiag = NoDiagonalRule();
    expect(noDiag.disablesDiagonals, isTrue);
    expect(RuleSet([noDiag]).allowDiagonals, isFalse);

    const edge = StartOnEdgeRule();
    expect(edge.canExtend([], const Position(0, 3), emptyBoard), isTrue);
    expect(edge.canExtend([], const Position(5, 2), emptyBoard), isTrue);
    expect(edge.canExtend([], const Position(2, 0), emptyBoard), isTrue);
    expect(edge.canExtend([], const Position(2, 5), emptyBoard), isTrue);
    expect(edge.canExtend([], const Position(2, 2), emptyBoard), isFalse);
    expect(
      edge.canExtend([const Position(0, 0)], const Position(1, 1), emptyBoard),
      isTrue,
    );
  });

  test('Vowel, letter-position, repeat, and double-letter rules', () {
    const minV2 = MinVowelsRule(2);
    expect(minV2.isWordAllowed('STAR'), isFalse);
    expect(minV2.isWordAllowed('STONE'), isTrue);

    const maxV1 = MaxVowelsRule(1);
    expect(maxV1.isWordAllowed('STAR'), isTrue);
    expect(maxV1.isWordAllowed('STONE'), isFalse);

    final mustR = MustContainRule('R');
    expect(mustR.isWordAllowed('STAR'), isTrue);
    expect(mustR.isWordAllowed('STONE'), isFalse);

    final startsS = StartsWithRule('S');
    expect(startsS.isWordAllowed('STAR'), isTrue);
    expect(startsS.isWordAllowed('CAT'), isFalse);

    final endsE = EndsWithRule('E');
    expect(endsE.isWordAllowed('STONE'), isTrue);
    expect(endsE.isWordAllowed('STAR'), isFalse);

    const noRepeat = NoRepeatLettersRule();
    expect(noRepeat.isWordAllowed('STAR'), isTrue);
    expect(noRepeat.isWordAllowed('TREE'), isFalse);

    const doubleL = DoubleLetterRule();
    expect(doubleL.isWordAllowed('TREE'), isTrue);
    expect(doubleL.isWordAllowed('STAR'), isFalse);
  });

  test(
    'RuleRegistry resolves all 15 rules and RuleSet.isSatisfiable detects contradictions',
    () async {
      final raw = await File('assets/dictionary/words.txt').readAsString();
      final dict = Dictionary.fromWordList(raw);

      const allRuleIds = [
        'no_letter',
        'min_length',
        'max_length',
        'exact_length',
        'min_vowels',
        'max_vowels',
        'must_contain',
        'starts_with',
        'ends_with',
        'no_repeat_letters',
        'double_letter',
        'downward_only',
        'rightward_only',
        'no_diagonal',
        'start_on_edge',
      ];
      for (final id in allRuleIds) {
        expect(RuleRegistry.isRegistered(id), isTrue, reason: '$id missing');
      }

      // Valid combo
      final valid = RuleSet(
        RuleRegistry.fromSpecs(const [
          RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
          RuleSpec(id: 'min_length', params: {'n': 4}),
          RuleSpec(id: 'no_diagonal'),
        ]),
      );
      expect(valid.isSatisfiable(dict), isTrue);

      // Contradiction: exact_length 4 + min_length 5
      final badLen = RuleSet(const [ExactLengthRule(4), MinLengthRule(5)]);
      expect(badLen.isSatisfiable(dict), isFalse);

      // Contradiction: double_letter + no_repeat_letters
      final badRepeat = RuleSet(const [
        DoubleLetterRule(),
        NoRepeatLettersRule(),
      ]);
      expect(badRepeat.isSatisfiable(dict), isFalse);

      // Contradiction: no_letter E + ends_with E
      final badLetter = RuleSet([NoLetterRule('E'), EndsWithRule('E')]);
      expect(badLetter.isSatisfiable(dict), isFalse);

      // Contradiction: downward + rightward + no_diagonal
      final badDir = RuleSet(const [
        DownwardOnlyRule(),
        RightwardOnlyRule(),
        NoDiagonalRule(),
      ]);
      expect(badDir.isSatisfiable(dict), isFalse);
    },
  );
}
