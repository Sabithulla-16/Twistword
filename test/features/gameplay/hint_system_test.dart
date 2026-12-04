import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/game_engine.dart';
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
  final dict = Dictionary.fromWordList('STONE\nSTAR\nCAT');
  const level = LevelDef(
    id: 1,
    chapter: 1,
    goal: ScoreGoal(500),
    maxMoves: 8,
    seed: 1,
  );

  test('Hint reveals letter-by-letter without changing selection or moves', () {
    final board = _boardFromRows([
      'STONEX',
      'ZXXXXX',
      'XXXXXX',
      'XXXXXX',
      'XXXXXX',
      'XXXXXX',
    ]);
    final engine = GameEngine(
      level: level,
      dictionary: dict,
      initialBoardOverride: board,
    );
    expect(engine.hintsLeft, GameConfig.hintsPerLevel);
    expect(GameConfig.hintsPerLevel, 5);

    final selection = <Position>[];
    final h1 = engine.requestHint(selection);
    expect(h1.type, HintOutcomeType.revealed);
    expect(h1.revealedTiles, const [Position(0, 0)]);
    expect(h1.startOrder, 1);
    expect(h1.consumedCharge, isTrue);
    expect(engine.hintsLeft, 4);
    expect(engine.movesLeft, 8);
    expect(selection, isEmpty);

    // Second press with nothing selected reveals tiles 1 & 2
    final h2 = engine.requestHint(selection);
    expect(h2.type, HintOutcomeType.revealed);
    expect(h2.revealedTiles, const [Position(0, 0), Position(0, 1)]);
    expect(engine.hintsLeft, 3);
    expect(engine.movesLeft, 8);
  });

  test(
    'Hint continues from partial selection (4 of 5) and resets on divergence/submit',
    () {
      final board = _boardFromRows([
        'STONEX',
        'CATXXX',
        'XXXXXX',
        'XXXXXX',
        'XXXXXX',
        'XXXXXX',
      ]);
      final engine = GameEngine(
        level: level,
        dictionary: dict,
        initialBoardOverride: board,
      );

      // Player selected STON (4 of 5) -> hint reveals only E at (0, 4)
      final partial = [
        const Position(0, 0),
        const Position(0, 1),
        const Position(0, 2),
        const Position(0, 3),
      ];
      final h = engine.requestHint(partial);
      expect(h.type, HintOutcomeType.revealed);
      expect(h.revealedTiles, const [Position(0, 4)]);
      expect(h.startOrder, 5);
      expect(engine.hintTarget?.word, 'STONE');
      expect(engine.hintsLeft, 4);

      // Divergence resets target
      engine.onSelectionChanged(const [Position(1, 0)]);
      expect(engine.hintTarget, isNull);

      // Selecting dead-end (0,0) -> (1,0) S->C gives backtrack message with 0 charge
      final deadEnd = engine.requestHint(const [
        Position(0, 0),
        Position(1, 0),
      ]);
      expect(deadEnd.type, HintOutcomeType.deadEndBacktrack);
      expect(deadEnd.consumedCharge, isFalse);
      expect(
        deadEnd.message,
        'Tap the first letter to clear or tap the last tile to undo.',
      );
      expect(deadEnd.revealedTiles, const [Position(1, 0)]);
      expect(engine.hintsLeft, 4);

      // Submitting clears target
      engine.requestHint(const []);
      expect(engine.hintTarget, isNotNull);
      engine.submit(const [Position(1, 0), Position(1, 1), Position(1, 2)]);
      expect(engine.hintTarget, isNull);
    },
  );
}
