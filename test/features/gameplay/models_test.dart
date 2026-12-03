import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  test('Position adjacency 4-dir and 8-dir', () {
    const center = Position(2, 2);
    expect(
      center.isAdjacentTo(const Position(2, 3), allowDiagonal: false),
      isTrue,
    );
    expect(
      center.isAdjacentTo(const Position(3, 3), allowDiagonal: false),
      isFalse,
    );
    expect(
      center.isAdjacentTo(const Position(3, 3), allowDiagonal: true),
      isTrue,
    );
    expect(center.isAdjacentTo(center, allowDiagonal: true), isFalse);
    expect(
      center.isAdjacentTo(const Position(4, 2), allowDiagonal: true),
      isFalse,
    );
  });

  test('LevelDef and Goal JSON round-trip', () {
    const level = LevelDef(
      id: 23,
      chapter: 3,
      introRuleId: 'combo',
      rules: [
        RuleSpec(id: 'must_contain', params: {'letter': 'A'}),
        RuleSpec(id: 'min_vowels', params: {'n': 2}),
      ],
      goal: CombinedGoal(250, 6),
      maxMoves: 9,
      seed: 183137,
    );

    final decoded = LevelDef.fromJson(level.toJson());
    expect(decoded, level);

    const scoreGoal = ScoreGoal(150);
    expect(Goal.fromJson(scoreGoal.toJson()), scoreGoal);

    const wordsGoal = WordsGoal(5, minLength: 4);
    expect(Goal.fromJson(wordsGoal.toJson()), wordsGoal);
  });

  test('GameSnapshot and Board JSON round-trip', () {
    final board = Board(
      rows: 2,
      cols: 2,
      cells: const [
        [Tile(id: 1, letter: 'S'), Tile(id: 2, letter: 'T', special: true)],
        [Tile(id: 3, letter: 'A'), null],
      ],
    );
    final snap = GameSnapshot(
      board: board,
      score: 45,
      movesLeft: 6,
      foundWords: const ['STAR'],
      bestWord: 'STAR',
      bestWordScore: 30,
      rngState: 98765,
      nextTileId: 40,
      hintsLeft: 2,
      shufflesLeft: 1,
      undosLeft: 3,
    );

    final decoded = GameSnapshot.fromJson(snap.toJson());
    expect(decoded, snap);
  });

  test('LevelDef moves-used star thresholds', () {
    const level = LevelDef(
      id: 1,
      chapter: 1,
      goal: ScoreGoal(100),
      maxMoves: 8,
      seed: 1,
      star3MaxMoves: 3,
      star2MaxMoves: 6,
    );
    expect(level.starsForMovesUsed(0), 3);
    expect(level.starsForMovesUsed(3), 3);
    expect(level.starsForMovesUsed(4), 2);
    expect(level.starsForMovesUsed(6), 2);
    expect(level.starsForMovesUsed(7), 1);
    expect(level.starsForMovesUsed(8), 1);
  });
}
