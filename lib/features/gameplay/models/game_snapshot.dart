import 'package:equatable/equatable.dart';

import 'board.dart';
import 'planted_word.dart';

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
    this.adRefillsUsed = 0,
    this.shuffleAdRefillsUsed = 0,
    this.paidHintsLeft = 0,
    this.paidShufflesLeft = 0,
    this.paidUndosLeft = 0,
    this.paidRefunded = false,
    required this.shufflesLeft,
    required this.undosLeft,
    List<PlantedWord> plantedSolution = const [],
    this.derivedMaxMoves,
    this.derivedStar3MaxMoves,
    this.derivedStar2MaxMoves,
    List<GameSnapshot> undoStack = const [],
  }) : foundWords = List.unmodifiable(foundWords),
       plantedSolution = List.unmodifiable(plantedSolution),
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
  final int adRefillsUsed;
  final int shuffleAdRefillsUsed;
  final int paidHintsLeft;
  final int paidShufflesLeft;
  final int paidUndosLeft;
  final bool paidRefunded;
  final int shufflesLeft;
  final int undosLeft;
  final List<PlantedWord> plantedSolution;
  final int? derivedMaxMoves;
  final int? derivedStar3MaxMoves;
  final int? derivedStar2MaxMoves;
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
    int? adRefillsUsed,
    int? shuffleAdRefillsUsed,
    int? paidHintsLeft,
    int? paidShufflesLeft,
    int? paidUndosLeft,
    bool? paidRefunded,
    int? shufflesLeft,
    int? undosLeft,
    List<PlantedWord>? plantedSolution,
    int? derivedMaxMoves,
    int? derivedStar3MaxMoves,
    int? derivedStar2MaxMoves,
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
      adRefillsUsed: adRefillsUsed ?? this.adRefillsUsed,
      shuffleAdRefillsUsed: shuffleAdRefillsUsed ?? this.shuffleAdRefillsUsed,
      paidHintsLeft: paidHintsLeft ?? this.paidHintsLeft,
      paidShufflesLeft: paidShufflesLeft ?? this.paidShufflesLeft,
      paidUndosLeft: paidUndosLeft ?? this.paidUndosLeft,
      paidRefunded: paidRefunded ?? this.paidRefunded,
      shufflesLeft: shufflesLeft ?? this.shufflesLeft,
      undosLeft: undosLeft ?? this.undosLeft,
      plantedSolution: plantedSolution ?? this.plantedSolution,
      derivedMaxMoves: derivedMaxMoves ?? this.derivedMaxMoves,
      derivedStar3MaxMoves: derivedStar3MaxMoves ?? this.derivedStar3MaxMoves,
      derivedStar2MaxMoves: derivedStar2MaxMoves ?? this.derivedStar2MaxMoves,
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
    'adRefillsUsed': adRefillsUsed,
    'shuffleAdRefillsUsed': shuffleAdRefillsUsed,
    if (paidHintsLeft > 0) 'paidHintsLeft': paidHintsLeft,
    if (paidShufflesLeft > 0) 'paidShufflesLeft': paidShufflesLeft,
    if (paidUndosLeft > 0) 'paidUndosLeft': paidUndosLeft,
    if (paidRefunded) 'paidRefunded': paidRefunded,
    'shufflesLeft': shufflesLeft,
    'undosLeft': undosLeft,
    if (plantedSolution.isNotEmpty)
      'plantedSolution': [for (final p in plantedSolution) p.toJson()],
    if (derivedMaxMoves != null) 'derivedMaxMoves': derivedMaxMoves,
    if (derivedStar3MaxMoves != null)
      'derivedStar3MaxMoves': derivedStar3MaxMoves,
    if (derivedStar2MaxMoves != null)
      'derivedStar2MaxMoves': derivedStar2MaxMoves,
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
    final rawPlanted = json['plantedSolution'];
    final parsedPlanted = <PlantedWord>[];
    if (rawPlanted is List) {
      for (final item in rawPlanted) {
        if (item is Map<String, dynamic>) {
          parsedPlanted.add(PlantedWord.fromJson(item));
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
      adRefillsUsed: (json['adRefillsUsed'] as num?)?.toInt().clamp(0, 99) ?? 0,
      shuffleAdRefillsUsed:
          (json['shuffleAdRefillsUsed'] as num?)?.toInt().clamp(0, 99) ?? 0,
      paidHintsLeft:
          (json['paidHintsLeft'] as num?)?.toInt().clamp(0, 999) ?? 0,
      paidShufflesLeft:
          (json['paidShufflesLeft'] as num?)?.toInt().clamp(0, 999) ?? 0,
      paidUndosLeft:
          (json['paidUndosLeft'] as num?)?.toInt().clamp(0, 999) ?? 0,
      paidRefunded: json['paidRefunded'] is bool
          ? json['paidRefunded'] as bool
          : false,
      shufflesLeft: (json['shufflesLeft'] as num).toInt(),
      undosLeft: (json['undosLeft'] as num).toInt(),
      plantedSolution: parsedPlanted,
      derivedMaxMoves: (json['derivedMaxMoves'] as num?)?.toInt(),
      derivedStar3MaxMoves: (json['derivedStar3MaxMoves'] as num?)?.toInt(),
      derivedStar2MaxMoves: (json['derivedStar2MaxMoves'] as num?)?.toInt(),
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
    adRefillsUsed,
    shuffleAdRefillsUsed,
    paidHintsLeft,
    paidShufflesLeft,
    paidUndosLeft,
    paidRefunded,
    shufflesLeft,
    undosLeft,
    plantedSolution,
    derivedMaxMoves,
    derivedStar3MaxMoves,
    derivedStar2MaxMoves,
    undoStack,
  ];
}
