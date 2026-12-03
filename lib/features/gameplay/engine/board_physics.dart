import '../../../core/utils/seeded_random.dart';
import '../models/models.dart';
import 'dictionary.dart';
import 'letter_generator.dart';
import 'rules.dart';
import 'solver.dart';

class PhysicsOutcome {
  const PhysicsOutcome({
    required this.board,
    required this.gravityMoves,
    required this.spawns,
    required this.nextTileId,
    required this.reshuffled,
  });

  final Board board;
  final List<TileMove> gravityMoves;
  final List<TileSpawn> spawns;
  final int nextTileId;
  final bool reshuffled;
}

/// Gravity, refill, board shuffle, and dead-board guard.
abstract final class BoardPhysics {
  static PhysicsOutcome clearGravityAndRefill({
    required Board board,
    required List<Position> clearedPositions,
    required LetterGenerator generator,
    required SeededRandom rng,
    required int nextTileId,
    required RuleSet rules,
    required Dictionary dictionary,
    Set<String> excludedWords = const {},
  }) {
    final cells = board.toMutableCells();

    for (final pos in clearedPositions) {
      if (board.inBounds(pos)) {
        cells[pos.row][pos.col] = null;
      }
    }

    final gravityMoves = <TileMove>[];
    final emptyPositions = <Position>[];

    for (var c = 0; c < board.cols; c++) {
      var writeRow = board.rows - 1;
      for (var r = board.rows - 1; r >= 0; r--) {
        final tile = cells[r][c];
        if (tile != null) {
          if (r != writeRow) {
            cells[writeRow][c] = tile;
            cells[r][c] = null;
            gravityMoves.add(
              TileMove(
                tileId: tile.id,
                from: Position(r, c),
                to: Position(writeRow, c),
              ),
            );
          }
          writeRow--;
        }
      }
      for (var r = 0; r <= writeRow; r++) {
        emptyPositions.add(Position(r, c));
      }
    }

    var rareCount = 0;
    for (var r = 0; r < board.rows; r++) {
      for (var c = 0; c < board.cols; c++) {
        final t = cells[r][c];
        if (t != null && GameConfig.rareLetters.contains(t.letter)) {
          rareCount++;
        }
      }
    }

    var currentNextId = nextTileId;
    var finalBoard = board.copyWithCells(cells);
    var spawns = <TileSpawn>[];
    var playable = false;

    for (var attempt = 0; attempt < 10; attempt++) {
      final attemptCells = [for (final row in cells) List<Tile?>.from(row)];
      final attemptSpawns = <TileSpawn>[];
      var attemptRare = rareCount;
      var idCursor = currentNextId;

      for (final pos in emptyPositions) {
        final tile = generator.nextRefillTile(
          rng,
          tileId: idCursor++,
          excludeRare: attemptRare >= GameConfig.maxRareLettersOnBoard,
        );
        if (GameConfig.rareLetters.contains(tile.letter)) {
          attemptRare++;
        }
        attemptCells[pos.row][pos.col] = tile;
        attemptSpawns.add(TileSpawn(tile: tile, to: pos));
      }

      final candidate = board.copyWithCells(attemptCells);
      spawns = attemptSpawns;
      finalBoard = candidate;

      if (BoardSolver.hasAtLeast(
        GameConfig.minPlayableWords,
        candidate,
        rules,
        dictionary,
        excludedWords: excludedWords,
      )) {
        currentNextId = idCursor;
        playable = true;
        break;
      }
    }

    if (!playable) {
      currentNextId += emptyPositions.length;
      finalBoard = shuffleBoard(
        finalBoard,
        rng,
        rules,
        dictionary,
        excludedWords: excludedWords,
      );
    }

    return PhysicsOutcome(
      board: finalBoard,
      gravityMoves: gravityMoves,
      spawns: spawns,
      nextTileId: currentNextId,
      reshuffled: !playable,
    );
  }

  static Board shuffleBoard(
    Board board,
    SeededRandom rng,
    RuleSet rules,
    Dictionary dictionary, {
    Set<String> excludedWords = const {},
  }) {
    final tiles = <Tile>[];
    for (final row in board.cells) {
      for (final tile in row) {
        if (tile != null) tiles.add(tile);
      }
    }

    Board? bestBoard;
    var bestCount = -1;

    for (var attempt = 0; attempt < 20; attempt++) {
      final copy = List<Tile>.from(tiles);
      rng.shuffle(copy);
      var idx = 0;
      final newCells = List.generate(board.rows, (_) {
        return List<Tile?>.generate(board.cols, (_) => copy[idx++]);
      });
      final candidate = board.copyWithCells(newCells);
      final found = BoardSolver.findAll(
        candidate,
        rules,
        dictionary,
        excludedWords: excludedWords,
        stopAtCount: GameConfig.minPlayableWords,
      );
      if (found.length >= GameConfig.minPlayableWords) {
        return candidate;
      }
      if (found.length > bestCount) {
        bestCount = found.length;
        bestBoard = candidate;
      }
    }

    return bestBoard ?? board;
  }
}
