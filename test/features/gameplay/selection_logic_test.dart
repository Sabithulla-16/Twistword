import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';
import 'package:twistword/features/gameplay/engine/selection_logic.dart';
import 'package:twistword/features/gameplay/models/models.dart';

Board _makeBoard(List<String> rows) {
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
  final board = _makeBoard(['STAR', 'TONE', 'RAIN', 'WIND']);

  test('Tapping single selected tile (first == last) clears selection', () {
    const rules = RuleSet([]);
    var res = SelectionLogic.tapTile([], const Position(0, 0), board, rules);
    expect(res.action, SelectionAction.added);
    expect(res.path, [const Position(0, 0)]);

    res = SelectionLogic.tapTile(res.path, const Position(0, 0), board, rules);
    expect(res.action, SelectionAction.cleared);
    expect(res.path, isEmpty);
  });

  test(
    'Tap selection adds adjacent tiles, clears on first tile, backtracks on last, ignores middle',
    () {
      const rules = RuleSet([]);
      var res = SelectionLogic.tapTile([], const Position(0, 0), board, rules);
      res = SelectionLogic.tapTile(
        res.path,
        const Position(0, 1),
        board,
        rules,
      );
      res = SelectionLogic.tapTile(
        res.path,
        const Position(0, 2),
        board,
        rules,
      );
      expect(res.action, SelectionAction.added);
      expect(SelectionLogic.wordFromPath(res.path, board), 'STA');

      // Tapping middle tile does nothing (ignoredAlreadySelected)
      final tapMiddle = SelectionLogic.tapTile(
        res.path,
        const Position(0, 1),
        board,
        rules,
      );
      expect(tapMiddle.action, SelectionAction.ignoredAlreadySelected);
      expect(tapMiddle.path, res.path);

      // Tapping last tile backtracks only the last tile
      final backtracked = SelectionLogic.tapTile(
        res.path,
        const Position(0, 2),
        board,
        rules,
      );
      expect(backtracked.action, SelectionAction.backtracked);
      expect(backtracked.path, [const Position(0, 0), const Position(0, 1)]);

      // Tapping first tile at length >= 2 clears the entire selection
      final cleared = SelectionLogic.tapTile(
        res.path,
        const Position(0, 0),
        board,
        rules,
      );
      expect(cleared.action, SelectionAction.cleared);
      expect(cleared.path, isEmpty);
    },
  );

  test(
    'Drag selection backtracks on second-to-last tile and never clears on first tile',
    () {
      const rules = RuleSet([]);
      const path3 = [Position(0, 0), Position(0, 1), Position(1, 1)];
      final back = SelectionLogic.dragEnter(
        path3,
        const Position(0, 1),
        board,
        rules,
      );
      expect(back.action, SelectionAction.backtracked);
      expect(back.path, const [Position(0, 0), Position(0, 1)]);

      // Dragging onto first tile from length >= 3 does NOT clear
      final dragFirst3 = SelectionLogic.dragEnter(
        path3,
        const Position(0, 0),
        board,
        rules,
      );
      expect(dragFirst3.action, SelectionAction.ignoredAlreadySelected);
      expect(dragFirst3.path, path3);

      // Dragging onto first tile from length == 2 backtracks to 1 (does not clear)
      const path2 = [Position(0, 0), Position(0, 1)];
      final dragFirst2 = SelectionLogic.dragEnter(
        path2,
        const Position(0, 0),
        board,
        rules,
      );
      expect(dragFirst2.action, SelectionAction.backtracked);
      expect(dragFirst2.path, const [Position(0, 0)]);
    },
  );

  test('Selection respects NoDiagonal, NoLetter, and DownwardOnly', () {
    final noDiag = RuleSet([const NoDiagonalRule()]);
    final diagTap = SelectionLogic.tapTile(
      const [Position(0, 0)],
      const Position(1, 1),
      board,
      noDiag,
    );
    expect(diagTap.action, SelectionAction.ignoredNonAdjacent);

    final noE = RuleSet([NoLetterRule('E')]);
    final restrictedTap = SelectionLogic.tapTile(
      const [Position(0, 3)],
      const Position(1, 3), // 'E' at (1,3)
      board,
      noE,
    );
    expect(restrictedTap.action, SelectionAction.ignoredRestricted);

    final downOnly = RuleSet([const DownwardOnlyRule()]);
    final sameRowTap = SelectionLogic.tapTile(
      const [Position(0, 0)],
      const Position(0, 1),
      board,
      downOnly,
    );
    expect(sameRowTap.action, SelectionAction.ignoredRuleBlocked);

    final downTap = SelectionLogic.tapTile(
      const [Position(0, 0)],
      const Position(1, 0),
      board,
      downOnly,
    );
    expect(downTap.action, SelectionAction.added);
  });
}
