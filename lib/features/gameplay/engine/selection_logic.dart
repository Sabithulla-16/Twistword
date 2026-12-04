import '../models/models.dart';
import 'rules.dart';

enum SelectionAction {
  added,
  backtracked,
  cleared,
  ignoredNonAdjacent,
  ignoredRestricted,
  ignoredRuleBlocked,
  ignoredMaxLength,
  ignoredAlreadySelected,
  ignoredSameTile,
}

class SelectionStepResult {
  const SelectionStepResult({required this.path, required this.action});

  final List<Position> path;
  final SelectionAction action;
}

/// Pure-Dart path selection logic for tap and drag interactions.
abstract final class SelectionLogic {
  static SelectionStepResult tapTile(
    List<Position> currentPath,
    Position pos,
    Board board,
    RuleSet rules,
  ) {
    final tile = board.tileAt(pos);
    if (tile == null || tile.struck) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredRestricted,
      );
    }

    if (currentPath.isEmpty) {
      if (tile.struck || rules.isTileRestricted(tile, board)) {
        return SelectionStepResult(
          path: currentPath,
          action: SelectionAction.ignoredRestricted,
        );
      }
      if (!rules.canExtend(const [], pos, board)) {
        return SelectionStepResult(
          path: currentPath,
          action: SelectionAction.ignoredRuleBlocked,
        );
      }
      return SelectionStepResult(path: [pos], action: SelectionAction.added);
    }

    if (pos == currentPath.first) {
      return const SelectionStepResult(
        path: [],
        action: SelectionAction.cleared,
      );
    }

    if (pos == currentPath.last) {
      return SelectionStepResult(
        path: currentPath.sublist(0, currentPath.length - 1),
        action: SelectionAction.backtracked,
      );
    }

    return _tryAppend(currentPath, pos, tile, board, rules);
  }

  static SelectionStepResult dragEnter(
    List<Position> currentPath,
    Position pos,
    Board board,
    RuleSet rules,
  ) {
    if (currentPath.isNotEmpty && pos == currentPath.last) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredSameTile,
      );
    }

    if (currentPath.length >= 2 && pos == currentPath[currentPath.length - 2]) {
      return SelectionStepResult(
        path: currentPath.sublist(0, currentPath.length - 1),
        action: SelectionAction.backtracked,
      );
    }

    final tile = board.tileAt(pos);
    if (tile == null || tile.struck) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredRestricted,
      );
    }

    if (currentPath.isEmpty) {
      if (tile.struck || rules.isTileRestricted(tile, board)) {
        return SelectionStepResult(
          path: currentPath,
          action: SelectionAction.ignoredRestricted,
        );
      }
      if (!rules.canExtend(const [], pos, board)) {
        return SelectionStepResult(
          path: currentPath,
          action: SelectionAction.ignoredRuleBlocked,
        );
      }
      return SelectionStepResult(path: [pos], action: SelectionAction.added);
    }

    return _tryAppend(currentPath, pos, tile, board, rules);
  }

  static SelectionStepResult _tryAppend(
    List<Position> currentPath,
    Position pos,
    Tile tile,
    Board board,
    RuleSet rules,
  ) {
    if (currentPath.contains(pos)) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredAlreadySelected,
      );
    }
    if (!currentPath.last.isAdjacentTo(
      pos,
      allowDiagonal: rules.allowDiagonals,
    )) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredNonAdjacent,
      );
    }
    if (currentPath.length >= rules.maxWordLength) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredMaxLength,
      );
    }
    if (tile.struck || rules.isTileRestricted(tile, board)) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredRestricted,
      );
    }
    if (!rules.canExtend(currentPath, pos, board)) {
      return SelectionStepResult(
        path: currentPath,
        action: SelectionAction.ignoredRuleBlocked,
      );
    }
    return SelectionStepResult(
      path: [...currentPath, pos],
      action: SelectionAction.added,
    );
  }

  static String wordFromPath(List<Position> path, Board board) {
    final buffer = StringBuffer();
    for (final p in path) {
      final t = board.tileAt(p);
      if (t != null) buffer.write(t.letter);
    }
    return buffer.toString();
  }
}
