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

  test('Tap selection adds adjacent tiles and backtracks on last tile', () {
    const rules = RuleSet([]);
    var res = SelectionLogic.tapTile([], const Position(0, 0), board, rules);
    expect(res.action, SelectionAction.added);

    res = SelectionLogic.tapTile(res.path, const Position(0, 1), board, rules);
    expect(res.action, SelectionAction.added);
    expect(SelectionLogic.wordFromPath(res.path, board), 'ST');

    // Tapping first tile when length >= 2 is ignored
    final tapFirst = SelectionLogic.tapTile(
      res.path,
      const Position(0, 0),
      board,
      rules,
    );
    expect(tapFirst.action, SelectionAction.ignoredAlreadySelected);

    // Tapping last tile backtracks
    res = SelectionLogic.tapTile(res.path, const Position(0, 1), board, rules);
    expect(res.action, SelectionAction.backtracked);
    expect(res.path, [const Position(0, 0)]);
  });

  test('Drag selection backtracks on second-to-last tile', () {
    const rules = RuleSet([]);
    const path = [Position(0, 0), Position(0, 1), Position(1, 1)];
    final res = SelectionLogic.dragEnter(
      path,
      const Position(0, 1),
      board,
      rules,
    );
    expect(res.action, SelectionAction.backtracked);
    expect(res.path, const [Position(0, 0), Position(0, 1)]);
  });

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
