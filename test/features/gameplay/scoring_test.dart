import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/engine/scoring.dart';
import 'package:twistword/features/gameplay/models/models.dart';

class _DoubleScoreRule extends LevelRule {
  const _DoubleScoreRule();

  @override
  String get id => 'double';
  @override
  String get title => 'DOUBLE';
  @override
  String get description => 'Doubles score.';
  @override
  String get validExample => 'STAR';
  @override
  String get invalidExample => '';

  @override
  int adjustScore(String word, int score) => score * 2;
}

void main() {
  test('Scoring matches spec example STAR = 30 and special bonus +50%', () {
    expect(Scoring.scoreWord('STAR'), 30);
    expect(Scoring.scoreWord('STAR', hasSpecialTile: true), 45);
    expect(Scoring.scoreWord('CAT'), 25); // (3+1+1)*5*1.0 = 25
    expect(Scoring.scoreWord('QUIZ'), 165); // (10+1+1+10)*5*1.5 = 165
    expect(Scoring.scoreWord('AT'), 0);
  });

  test(
    'Scoring.scorePath detects special tiles and applies rule adjustScore',
    () {
      final board = Board(
        rows: 2,
        cols: 2,
        cells: const [
          [Tile(id: 1, letter: 'S'), Tile(id: 2, letter: 'T', special: true)],
          [Tile(id: 3, letter: 'R'), Tile(id: 4, letter: 'A')],
        ],
      );
      const path = [
        Position(0, 0),
        Position(0, 1),
        Position(1, 1),
        Position(1, 0),
      ];
      expect(Scoring.scorePath(path, board), 45);
      expect(
        Scoring.scorePath(
          path,
          board,
          rules: const RuleSet([_DoubleScoreRule()]),
        ),
        90,
      );
    },
  );
}
