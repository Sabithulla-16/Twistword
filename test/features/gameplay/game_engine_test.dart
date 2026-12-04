import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/game_engine.dart';
import 'package:twistword/features/gameplay/engine/selection_logic.dart';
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
    'Submit strikes tiles in-place without moving or replacing them, and struck tiles cannot be selected',
    () {
      final engine = GameEngine(level: level1, dictionary: dict);
      final initialMoves = engine.movesLeft;
      final planted = engine.plantedSolution.first;

      final shortRes = engine.submit([
        const Position(0, 0),
        const Position(0, 1),
      ]);
      expect(shortRes.status, SubmitStatus.tooShort);
      expect(engine.movesLeft, initialMoves);

      final validRes = engine.submit(planted.path);
      expect(validRes.status, SubmitStatus.valid);
      expect(validRes.struckPositions, planted.path);
      expect(engine.movesLeft, initialMoves - 1);
      expect(engine.score, validRes.wordScore);

      // Every tile stays in its exact position; submitted tiles are struck.
      for (final p in planted.path) {
        final t = engine.board.tileAt(p)!;
        expect(t.struck, isTrue);
        // Struck tiles cannot be tapped or dragged.
        final tap = SelectionLogic.tapTile(
          const [],
          p,
          engine.board,
          engine.rules,
        );
        expect(tap.action, SelectionAction.ignoredRestricted);
      }
    },
  );

  test('Undo un-strikes tiles and restores exact state', () {
    final engine = GameEngine(level: level1, dictionary: dict);
    final planted = engine.plantedSolution.first;
    final initialBoard = engine.board;
    final initialMoves = engine.movesLeft;

    final res1 = engine.submit(planted.path);
    expect(res1.isValid, isTrue);
    final afterSubmitBoard = engine.board;
    expect(engine.canUndo, isTrue);

    expect(engine.undo(), isTrue);
    expect(engine.undosLeft, 2);
    expect(engine.movesLeft, initialMoves);
    expect(engine.score, 0);
    expect(engine.board, initialBoard);
    for (final p in planted.path) {
      expect(engine.board.tileAt(p)!.struck, isFalse);
    }

    // Replaying same move produces identical board
    final res2 = engine.submit(planted.path);
    expect(res2.isValid, isTrue);
    expect(engine.board, afterSubmitBoard);
  });

  test('Shuffle only rearranges unstruck tiles; struck tiles stay fixed', () {
    final engine = GameEngine(level: level1, dictionary: dict);
    final firstWord = engine.plantedSolution.first;
    expect(engine.submit(firstWord.path).isValid, isTrue);

    final struckPositions = firstWord.path.toSet();
    final struckTilesBefore = {
      for (final p in struckPositions) p: engine.board.tileAt(p),
    };

    final shuf1 = engine.shuffle();
    expect(shuf1.success, isTrue);
    expect(engine.shufflesLeft, 1);

    for (final p in struckPositions) {
      expect(engine.board.tileAt(p), struckTilesBefore[p]);
      expect(engine.board.tileAt(p)!.struck, isTrue);
    }

    final shuf2 = engine.shuffle();
    expect(shuf2.success, isTrue);
    expect(engine.shufflesLeft, 0);
    expect(engine.shuffle().success, isFalse);
  });

  test(
    'Dead-end detection triggers GameStatus.noWayForward and undo recovers',
    () {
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
            Tile(id: 5, letter: 'X'),
            Tile(id: 6, letter: 'Z'),
          ],
          [
            Tile(id: 7, letter: 'Q'),
            Tile(id: 8, letter: 'X'),
            Tile(id: 9, letter: 'Z'),
          ],
        ],
      );
      final engine = GameEngine(
        level: const LevelDef(
          id: 1,
          chapter: 1,
          goal: WordsGoal(2, minLength: 4),
          maxMoves: 4,
          seed: 1,
          gridSize: 3,
        ),
        dictionary: dict,
        initialBoardOverride: craftedBoard,
      );

      // Submit STAR -> leaves only X, Z, Q, X, Z (cannot form another word)
      final res = engine.submit(const [
        Position(0, 0),
        Position(0, 1),
        Position(0, 2),
        Position(1, 0),
      ]);
      expect(res.isValid, isTrue);
      expect(res.gameStatus, GameStatus.noWayForward);
      expect(engine.status, GameStatus.noWayForward);

      // Undo recovers back to playing
      expect(engine.undo(), isTrue);
      expect(engine.status, GameStatus.playing);
    },
  );

  test(
    'Save & restore round-trip preserves struck tiles and planted solution',
    () {
      final engine = GameEngine(level: level1, dictionary: dict);
      final first = engine.plantedSolution.first;
      expect(engine.submit(first.path).isValid, isTrue);

      final snap = engine.snapshot();
      final json = snap.toJson();
      final restoredSnap = GameSnapshot.fromJson(json);

      final resumed = GameEngine(
        level: engine.level,
        dictionary: dict,
        resumeSnapshot: restoredSnap,
      );
      expect(resumed.foundWords, engine.foundWords);
      expect(resumed.score, engine.score);
      expect(resumed.movesLeft, engine.movesLeft);
      expect(resumed.plantedSolution, engine.plantedSolution);
      expect(resumed.board, engine.board);
      for (final p in first.path) {
        expect(resumed.board.tileAt(p)!.struck, isTrue);
      }
    },
  );
}
