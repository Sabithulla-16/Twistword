import 'package:equatable/equatable.dart';

import 'board.dart';

/// Complete serializable snapshot of an active game (for undo & resume).
class GameSnapshot extends Equatable {
  GameSnapshot({
    required this.board,
    required this.score,
    required this.movesLeft,
    required List<String> foundWords,
    required this.bestWord,
    required this.bestWordScore,
    required this.rngState,
    required this.nextTileId,
    required this.hintsLeft,
    required this.shufflesLeft,
    required this.undosLeft,
    List<GameSnapshot> undoStack = const [],
  }) : foundWords = List.unmodifiable(foundWords),
       undoStack = List.unmodifiable(undoStack);

  final Board board;
  final int score;
  final int movesLeft;
  final List<String> foundWords;
  final String bestWord;
  final int bestWordScore;
  final int rngState;
  final int nextTileId;
  final int hintsLeft;
  final int shufflesLeft;
  final int undosLeft;
  final List<GameSnapshot> undoStack;

  GameSnapshot copyWith({
    Board? board,
    int? score,
    int? movesLeft,
    List<String>? foundWords,
    String? bestWord,
    int? bestWordScore,
    int? rngState,
    int? nextTileId,
    int? hintsLeft,
    int? shufflesLeft,
    int? undosLeft,
    List<GameSnapshot>? undoStack,
  }) {
    return GameSnapshot(
      board: board ?? this.board,
      score: score ?? this.score,
      movesLeft: movesLeft ?? this.movesLeft,
      foundWords: foundWords ?? this.foundWords,
      bestWord: bestWord ?? this.bestWord,
      bestWordScore: bestWordScore ?? this.bestWordScore,
      rngState: rngState ?? this.rngState,
      nextTileId: nextTileId ?? this.nextTileId,
      hintsLeft: hintsLeft ?? this.hintsLeft,
      shufflesLeft: shufflesLeft ?? this.shufflesLeft,
      undosLeft: undosLeft ?? this.undosLeft,
      undoStack: undoStack ?? this.undoStack,
    );
  }

  Map<String, dynamic> toJson() => {
    'board': board.toJson(),
    'score': score,
    'movesLeft': movesLeft,
    'foundWords': foundWords,
    'bestWord': bestWord,
    'bestWordScore': bestWordScore,
    'rngState': rngState,
    'nextTileId': nextTileId,
    'hintsLeft': hintsLeft,
    'shufflesLeft': shufflesLeft,
    'undosLeft': undosLeft,
    if (undoStack.isNotEmpty)
      'undoStack': [for (final s in undoStack) s.toJson()],
  };

  factory GameSnapshot.fromJson(Map<String, dynamic> json) {
    final rawUndo = json['undoStack'];
    final parsedUndo = <GameSnapshot>[];
    if (rawUndo is List) {
      for (final item in rawUndo.take(3)) {
        if (item is Map<String, dynamic>) {
          parsedUndo.add(GameSnapshot.fromJson(item));
        }
      }
    }
    return GameSnapshot(
      board: Board.fromJson(json['board'] as Map<String, dynamic>),
      score: (json['score'] as num).toInt(),
      movesLeft: (json['movesLeft'] as num).toInt(),
      foundWords: (json['foundWords'] as List<dynamic>).cast<String>(),
      bestWord: json['bestWord'] as String? ?? '',
      bestWordScore: (json['bestWordScore'] as num?)?.toInt() ?? 0,
      rngState: (json['rngState'] as num).toInt(),
      nextTileId: (json['nextTileId'] as num).toInt(),
      hintsLeft: (json['hintsLeft'] as num).toInt(),
      shufflesLeft: (json['shufflesLeft'] as num).toInt(),
      undosLeft: (json['undosLeft'] as num).toInt(),
      undoStack: parsedUndo,
    );
  }

  @override
  List<Object?> get props => [
    board,
    score,
    movesLeft,
    foundWords,
    bestWord,
    bestWordScore,
    rngState,
    nextTileId,
    hintsLeft,
    shufflesLeft,
    undosLeft,
    undoStack,
  ];
}
