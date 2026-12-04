import 'package:equatable/equatable.dart';

import 'tile.dart';

enum SubmitStatus { valid, tooShort, ruleViolation, notAWord, duplicate }

enum GameStatus { playing, completed, failed, noWayForward }

/// Result returned by `GameEngine.submit` describing outcome and animations.
class SubmitResult extends Equatable {
  const SubmitResult({
    required this.status,
    required this.word,
    this.wordScore = 0,
    this.struckPositions = const [],
    required this.gameStatus,
    this.usedSpecial = false,
    this.violatedRuleId,
    this.violatedRuleTitle,
  });

  final SubmitStatus status;
  final String word;
  final int wordScore;
  final List<Position> struckPositions;
  final GameStatus gameStatus;
  final bool usedSpecial;
  final String? violatedRuleId;
  final String? violatedRuleTitle;

  bool get isValid => status == SubmitStatus.valid;

  @override
  List<Object?> get props => [
    status,
    word,
    wordScore,
    struckPositions,
    gameStatus,
    usedSpecial,
    violatedRuleId,
    violatedRuleTitle,
  ];
}
