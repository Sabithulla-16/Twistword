import 'package:equatable/equatable.dart';

import 'tile.dart';

enum SubmitStatus { valid, tooShort, ruleViolation, notAWord, duplicate }

enum GameStatus { playing, completed, failed }

/// Animation record for an existing tile falling down under gravity.
class TileMove extends Equatable {
  const TileMove({required this.tileId, required this.from, required this.to});

  final int tileId;
  final Position from;
  final Position to;

  @override
  List<Object?> get props => [tileId, from, to];
}

/// Animation record for a newly generated tile dropping into a column.
class TileSpawn extends Equatable {
  const TileSpawn({required this.tile, required this.to});

  final Tile tile;
  final Position to;

  @override
  List<Object?> get props => [tile, to];
}

/// Result returned by `GameEngine.submit` describing outcome and animations.
class SubmitResult extends Equatable {
  const SubmitResult({
    required this.status,
    required this.word,
    this.wordScore = 0,
    this.clearedPositions = const [],
    this.gravityMoves = const [],
    this.spawns = const [],
    required this.gameStatus,
    this.reshuffled = false,
    this.usedSpecial = false,
    this.violatedRuleId,
    this.violatedRuleTitle,
  });

  final SubmitStatus status;
  final String word;
  final int wordScore;
  final List<Position> clearedPositions;
  final List<TileMove> gravityMoves;
  final List<TileSpawn> spawns;
  final GameStatus gameStatus;
  final bool reshuffled;
  final bool usedSpecial;
  final String? violatedRuleId;
  final String? violatedRuleTitle;

  bool get isValid => status == SubmitStatus.valid;

  @override
  List<Object?> get props => [
    status,
    word,
    wordScore,
    clearedPositions,
    gravityMoves,
    spawns,
    gameStatus,
    reshuffled,
    usedSpecial,
    violatedRuleId,
    violatedRuleTitle,
  ];
}
