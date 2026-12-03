import 'package:equatable/equatable.dart';

import 'game_config.dart';

/// Declarative rule specification attached to a [LevelDef].
class RuleSpec extends Equatable {
  const RuleSpec({required this.id, this.params = const {}});

  final String id;
  final Map<String, dynamic> params;

  Map<String, dynamic> toJson() => {
    'id': id,
    if (params.isNotEmpty) 'params': params,
  };

  factory RuleSpec.fromJson(Map<String, dynamic> json) {
    return RuleSpec(
      id: json['id'] as String,
      params: (json['params'] as Map<String, dynamic>?) ?? const {},
    );
  }

  @override
  List<Object?> get props => [id, params];
}

/// Level completion objective.
sealed class Goal extends Equatable {
  const Goal();

  Map<String, dynamic> toJson();

  factory Goal.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String;
    return switch (type) {
      'score' => ScoreGoal((json['target'] as num).toInt()),
      'words' => WordsGoal(
        (json['count'] as num).toInt(),
        minLength: (json['minLength'] as num?)?.toInt() ?? 3,
      ),
      'combined' => CombinedGoal(
        (json['targetScore'] as num).toInt(),
        (json['wordCount'] as num).toInt(),
      ),
      _ => throw ArgumentError('Unknown goal type: $type'),
    };
  }
}

class ScoreGoal extends Goal {
  const ScoreGoal(this.target);

  final int target;

  @override
  Map<String, dynamic> toJson() => {'type': 'score', 'target': target};

  @override
  List<Object?> get props => [target];
}

class WordsGoal extends Goal {
  const WordsGoal(this.count, {this.minLength = 3});

  final int count;
  final int minLength;

  @override
  Map<String, dynamic> toJson() => {
    'type': 'words',
    'count': count,
    'minLength': minLength,
  };

  @override
  List<Object?> get props => [count, minLength];
}

class CombinedGoal extends Goal {
  const CombinedGoal(this.targetScore, this.wordCount);

  final int targetScore;
  final int wordCount;

  @override
  Map<String, dynamic> toJson() => {
    'type': 'combined',
    'targetScore': targetScore,
    'wordCount': wordCount,
  };

  @override
  List<Object?> get props => [targetScore, wordCount];
}

/// Data-driven definition for a single TwistWord level.
class LevelDef extends Equatable {
  const LevelDef({
    required this.id,
    required this.chapter,
    this.introRuleId,
    this.rules = const [],
    required this.goal,
    required this.maxMoves,
    required this.seed,
    this.gridSize = GameConfig.defaultGridSize,
    this.star3MaxMoves,
    this.star2MaxMoves,
  });

  final int id;
  final int chapter;
  final String? introRuleId;
  final List<RuleSpec> rules;
  final Goal goal;
  final int maxMoves;
  final int seed;
  final int gridSize;
  final int? star3MaxMoves;
  final int? star2MaxMoves;

  int get effectiveStar3MaxMoves =>
      star3MaxMoves ??
      (maxMoves <= 2 ? 1 : (maxMoves * 0.5).floor().clamp(1, maxMoves - 2));

  int get effectiveStar2MaxMoves =>
      star2MaxMoves ??
      (maxMoves <= 2
          ? maxMoves
          : (maxMoves * 0.75).floor().clamp(
              effectiveStar3MaxMoves + 1,
              maxMoves - 1,
            ));

  /// Computes 1–3 stars earned for a given number of moves used.
  int starsForMovesUsed(int movesUsed) {
    if (movesUsed <= effectiveStar3MaxMoves) return 3;
    if (movesUsed <= effectiveStar2MaxMoves) return 2;
    return 1;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'chapter': chapter,
    if (introRuleId != null) 'introRuleId': introRuleId,
    'rules': [for (final r in rules) r.toJson()],
    'goal': goal.toJson(),
    'maxMoves': maxMoves,
    'seed': seed,
    'gridSize': gridSize,
    if (star3MaxMoves != null) 'star3MaxMoves': star3MaxMoves,
    if (star2MaxMoves != null) 'star2MaxMoves': star2MaxMoves,
  };

  factory LevelDef.fromJson(Map<String, dynamic> json) {
    final rawRules = json['rules'] as List<dynamic>? ?? const [];
    return LevelDef(
      id: (json['id'] as num).toInt(),
      chapter: (json['chapter'] as num).toInt(),
      introRuleId: json['introRuleId'] as String?,
      rules: [
        for (final r in rawRules) RuleSpec.fromJson(r as Map<String, dynamic>),
      ],
      goal: Goal.fromJson(json['goal'] as Map<String, dynamic>),
      maxMoves: (json['maxMoves'] as num).toInt(),
      seed: (json['seed'] as num).toInt(),
      gridSize:
          (json['gridSize'] as num?)?.toInt() ?? GameConfig.defaultGridSize,
      star3MaxMoves: (json['star3MaxMoves'] as num?)?.toInt(),
      star2MaxMoves: (json['star2MaxMoves'] as num?)?.toInt(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    chapter,
    introRuleId,
    rules,
    goal,
    maxMoves,
    seed,
    gridSize,
    star3MaxMoves,
    star2MaxMoves,
  ];
}
