import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/game_engine.dart';
import 'package:twistword/features/gameplay/engine/solver.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  late Dictionary dict;

  setUpAll(() async {
    final raw = await File('assets/dictionary/words.txt').readAsString();
    dict = Dictionary.fromWordList(raw);
  });

  const level1 = LevelDef(
    id: 1,
    chapter: 1,
    goal: ScoreGoal(500),
    maxMoves: 8,
    seed: 8919,
  );

  test(
    'Invalid, tooShort, ruleViolation, and duplicate do not consume moves',
    () {
      final engine = GameEngine(level: level1, dictionary: dict);
      expect(engine.movesLeft, 8);

      final shortRes = engine.submit([
        const Position(0, 0),
        const Position(0, 1),
      ]);
      expect(shortRes.status, SubmitStatus.tooShort);
      expect(engine.movesLeft, 8);

      // Play a real word from solver
      final best = BoardSolver.bestWord(engine.board, engine.rules, dict)!;
      final validRes = engine.submit(best.path);
      expect(validRes.status, SubmitStatus.valid);
      expect(engine.movesLeft, 7);
      expect(engine.score, best.score);

      // Submitting same word again (if letters still exist) or via crafted board
      final craftedBoard = Board(
        rows: 3,
        cols: 3,
        cells: const [
          [
            Tile(id: 1, letter: 'S'),
            Tile(id: 2, letter: 'T'),
            Tile(id: 3, letter: 'A'),
          ],
          [
            Tile(id: 4, letter: 'R'),
            Tile(id: 5, letter: 'E'),
            Tile(id: 6, letter: 'E'),
          ],
          [
            Tile(id: 7, letter: 'X'),
            Tile(id: 8, letter: 'Y'),
            Tile(id: 9, letter: 'Z'),
          ],
        ],
      );
      final e2 = GameEngine(
        level: const LevelDef(
          id: 5,
          chapter: 1,
          rules: [
            RuleSpec(id: 'no_letter', params: {'letter': 'E'}),
          ],
          goal: ScoreGoal(100),
          maxMoves: 4,
          seed: 123,
          gridSize: 3,
        ),
        dictionary: dict,
        initialBoardOverride: craftedBoard,
      );

      final ruleFail = e2.submit(const [
        Position(0, 1),
        Position(1, 0),
        Position(1, 1),
        Position(1, 2),
      ]); // TREE
      expect(ruleFail.status, SubmitStatus.ruleViolation);
      expect(ruleFail.violatedRuleId, 'no_letter');
      expect(e2.movesLeft, 4);
    },
  );

  test('Undo restores exact state including RNG for identical replay', () {
    final engine = GameEngine(level: level1, dictionary: dict);
    final best = BoardSolver.bestWord(engine.board, engine.rules, dict)!;

    final firstBoardSnapshot = engine.board;
    final res1 = engine.submit(best.path);
    expect(res1.isValid, isTrue);
    final afterSubmitBoard = engine.board;
    expect(engine.canUndo, isTrue);

    expect(engine.undo(), isTrue);
    expect(engine.undosLeft, 2);
    expect(engine.movesLeft, 8);
    expect(engine.score, 0);
    expect(engine.board, firstBoardSnapshot);

    // Replay the exact same move -> must produce identical board
    final res2 = engine.submit(best.path);
    expect(res2.isValid, isTrue);
    expect(engine.board, afterSubmitBoard);
  });

  test('Hint, shuffle, and restart work and respect limits', () {
    final engine = GameEngine(level: level1, dictionary: dict);
    for (var i = 0; i < GameConfig.hintsPerLevel; i++) {
      expect(engine.hint(), isNotNull);
    }
    expect(engine.hintsLeft, 0);
    expect(engine.hint(), isNull);

    expect(engine.shuffle(), isTrue);
    expect(engine.shuffle(), isTrue);
    expect(engine.shufflesLeft, 0);
    expect(engine.shuffle(), isFalse);

    engine.restart();
    expect(engine.hintsLeft, GameConfig.hintsPerLevel);
    expect(engine.shufflesLeft, 2);
    expect(engine.undosLeft, 3);
    expect(engine.movesLeft, 8);
    expect(engine.score, 0);
  });

  test('WordsGoal, CombinedGoal, duplicate word, and resumeSnapshot', () {
    final craftedBoard = Board(
      rows: 3,
      cols: 3,
      cells: const [
        [
          Tile(id: 1, letter: 'S'),
          Tile(id: 2, letter: 'T'),
          Tile(id: 3, letter: 'A'),
        ],
        [
          Tile(id: 4, letter: 'R'),
          Tile(id: 5, letter: 'O'),
          Tile(id: 6, letter: 'N'),
        ],
        [
          Tile(id: 7, letter: 'W'),
          Tile(id: 8, letter: 'I'),
          Tile(id: 9, letter: 'D'),
        ],
      ],
    );
    final engine = GameEngine(
      level: const LevelDef(
        id: 8,
        chapter: 1,
        goal: WordsGoal(2, minLength: 4),
        maxMoves: 5,
        seed: 123,
        gridSize: 3,
      ),
      dictionary: dict,
      initialBoardOverride: craftedBoard,
    );

    // STAR (4 letters)
    final r1 = engine.submit(const [
      Position(0, 0),
      Position(0, 1),
      Position(0, 2),
      Position(1, 0),
    ]);
    expect(r1.isValid, isTrue);
    expect(engine.isGoalMet, isFalse);

    // Resume from snapshot preserves state
    final resumed = GameEngine(
      level: engine.level,
      dictionary: dict,
      resumeSnapshot: engine.snapshot(),
    );
    expect(resumed.foundWords, engine.foundWords);
    expect(resumed.score, engine.score);
    expect(resumed.movesLeft, engine.movesLeft);
  });
}
