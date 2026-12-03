import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/utils/seeded_random.dart';
import 'package:twistword/features/gameplay/engine/board_physics.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/letter_generator.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/models/models.dart';

void main() {
  test('Gravity preserves tile order and IDs, refill leaves no nulls', () {
    final dict = Dictionary.fromWordList(
      'star\nstone\ntree\nwind\nrain\ntone\n',
    );
    final board = Board(
      rows: 4,
      cols: 4,
      cells: const [
        [
          Tile(id: 1, letter: 'S'),
          Tile(id: 2, letter: 'T'),
          Tile(id: 3, letter: 'A'),
          Tile(id: 4, letter: 'R'),
        ],
        [
          Tile(id: 5, letter: 'O'),
          Tile(id: 6, letter: 'N'),
          Tile(id: 7, letter: 'E'),
          Tile(id: 8, letter: 'W'),
        ],
        [
          Tile(id: 9, letter: 'I'),
          Tile(id: 10, letter: 'N'),
          Tile(id: 11, letter: 'D'),
          Tile(id: 12, letter: 'S'),
        ],
        [
          Tile(id: 13, letter: 'R'),
          Tile(id: 14, letter: 'A'),
          Tile(id: 15, letter: 'I'),
          Tile(id: 16, letter: 'N'),
        ],
      ],
    );

    const rules = RuleSet([]);
    final generator = LetterGenerator(rules: rules, allowSpecials: false);
    final rng = SeededRandom(42);

    // Clear bottom row tiles in col 0 and col 1
    final outcome = BoardPhysics.clearGravityAndRefill(
      board: board,
      clearedPositions: const [Position(3, 0), Position(2, 1)],
      generator: generator,
      rng: rng,
      nextTileId: 17,
      rules: rules,
      dictionary: dict,
    );

    // Verify no nulls
    for (final row in outcome.board.cells) {
      for (final cell in row) {
        expect(cell, isNotNull);
      }
    }

    if (!outcome.reshuffled) {
      // Col 0: tiles 1, 5, 9 each dropped by 1 row
      expect(outcome.board.cells[1][0]!.id, 1);
      expect(outcome.board.cells[2][0]!.id, 5);
      expect(outcome.board.cells[3][0]!.id, 9);
      // Col 1: tiles 2, 6 dropped by 1 row; tile 14 stayed at (3,1)
      expect(outcome.board.cells[1][1]!.id, 2);
      expect(outcome.board.cells[2][1]!.id, 6);
      expect(outcome.board.cells[3][1]!.id, 14);
      expect(outcome.spawns.length, 2);
    }
  });
}
