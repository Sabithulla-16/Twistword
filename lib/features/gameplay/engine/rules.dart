import '../models/models.dart';

/// Base interface for all TwistWord gameplay twist rules.
abstract class LevelRule {
  const LevelRule();

  String get id;
  String get title;
  String get description;
  String get validExample;
  String get invalidExample;

  /// Whether [tile] is muted and unselectable on [board].
  bool isTileRestricted(Tile tile, Board board) => false;

  /// Whether [next] can extend [path] on [board] (beyond basic adjacency).
  bool canExtend(List<Position> path, Position next, Board board) => true;

  /// Whether [word] satisfies this rule.
  bool isWordAllowed(String word) => true;

  /// Optional score modifier applied after length & special-tile bonuses.
  int adjustScore(String word, int score) => score;

  /// Whether this rule restricts adjacency to 4-directional orthogonal only.
  bool get disablesDiagonals => false;

  /// Optional upper bound on word length (null = no rule-specific cap).
  int? get maxWordLength => null;
}

class NoLetterRule extends LevelRule {
  NoLetterRule(String letter) : letter = letter.toUpperCase();

  final String letter;

  @override
  String get id => 'no_letter';

  @override
  String get title => 'NO LETTER $letter';

  @override
  String get description => 'Words cannot contain the letter $letter.';

  @override
  String get validExample => letter == 'E' ? 'STAR' : 'WIND';

  @override
  String get invalidExample => switch (letter) {
    'E' => 'TREE',
    'A' => 'STAR',
    'T' => 'TREE',
    _ => '${letter}EST',
  };

  @override
  bool isTileRestricted(Tile tile, Board board) =>
      tile.letter.toUpperCase() == letter;

  @override
  bool isWordAllowed(String word) => !word.toUpperCase().contains(letter);
}

class MinLengthRule extends LevelRule {
  const MinLengthRule(this.minLength);

  final int minLength;

  @override
  String get id => 'min_length';

  @override
  String get title => 'MIN LENGTH $minLength';

  @override
  String get description => 'Words must be at least $minLength letters long.';

  @override
  String get validExample => minLength >= 5 ? 'STONE' : 'STAR';

  @override
  String get invalidExample => minLength >= 5 ? 'STAR' : 'CAT';

  @override
  bool isWordAllowed(String word) => word.length >= minLength;
}

class ExactLengthRule extends LevelRule {
  const ExactLengthRule(this.length);

  final int length;

  @override
  String get id => 'exact_length';

  @override
  String get title => 'EXACTLY $length LETTERS';

  @override
  String get description => 'Every word must have exactly $length letters.';

  @override
  String get validExample => length == 4 ? 'STAR' : 'STONE';

  @override
  String get invalidExample => length == 4 ? 'STONE' : 'STAR';

  @override
  int? get maxWordLength => length;

  @override
  bool isWordAllowed(String word) => word.length == length;
}

class DownwardOnlyRule extends LevelRule {
  const DownwardOnlyRule();

  @override
  String get id => 'downward_only';

  @override
  String get title => 'DOWNWARD ONLY';

  @override
  String get description =>
      'Each next letter must be in the row directly below the previous.';

  @override
  String get validExample => 'S↓T↓A↓R';

  @override
  String get invalidExample => 'S→T→A→R';

  @override
  bool canExtend(List<Position> path, Position next, Board board) {
    if (path.isEmpty) return true;
    return next.row == path.last.row + 1;
  }
}

class NoDiagonalRule extends LevelRule {
  const NoDiagonalRule();

  @override
  String get id => 'no_diagonal';

  @override
  String get title => 'NO DIAGONALS';

  @override
  String get description =>
      'Connect letters horizontally or vertically only (no diagonals).';

  @override
  String get validExample => 'S→T↓A→R';

  @override
  String get invalidExample => 'S↘T→A';

  @override
  bool get disablesDiagonals => true;
}

class MinVowelsRule extends LevelRule {
  const MinVowelsRule(this.minVowels);

  final int minVowels;

  @override
  String get id => 'min_vowels';

  @override
  String get title =>
      'AT LEAST $minVowels ${minVowels == 1 ? 'VOWEL' : 'VOWELS'}';

  @override
  String get description =>
      'Words must contain at least $minVowels vowels (A, E, I, O, U).';

  @override
  String get validExample => 'STONE';

  @override
  String get invalidExample => 'STAR';

  @override
  bool isWordAllowed(String word) {
    var count = 0;
    final upper = word.toUpperCase();
    for (var i = 0; i < upper.length; i++) {
      if (GameConfig.vowels.contains(upper[i])) count++;
    }
    return count >= minVowels;
  }
}

class MustContainRule extends LevelRule {
  MustContainRule(String letter) : letter = letter.toUpperCase();

  final String letter;

  @override
  String get id => 'must_contain';

  @override
  String get title => 'MUST USE "$letter"';

  @override
  String get description => 'Every word must include the letter $letter.';

  @override
  String get validExample => switch (letter) {
    'R' => 'STAR',
    'S' => 'STONE',
    'A' => 'RAIN',
    'T' => 'TWIST',
    _ => '${letter}AT',
  };

  @override
  String get invalidExample => switch (letter) {
    'R' => 'STONE',
    'S' => 'RAIN',
    'A' => 'STONE',
    'T' => 'RAIN',
    _ => 'WIND',
  };

  @override
  bool isWordAllowed(String word) => word.toUpperCase().contains(letter);
}

/// Maps declarative [RuleSpec] entries into concrete [LevelRule] instances.
abstract final class RuleRegistry {
  static final Map<String, LevelRule Function(Map<String, dynamic>)>
  _factories = {
    'no_letter': (p) => NoLetterRule(p['letter'] as String? ?? 'E'),
    'min_length': (p) => MinLengthRule((p['n'] as num?)?.toInt() ?? 4),
    'exact_length': (p) => ExactLengthRule((p['n'] as num?)?.toInt() ?? 5),
    'downward_only': (_) => const DownwardOnlyRule(),
    'no_diagonal': (_) => const NoDiagonalRule(),
    'min_vowels': (p) => MinVowelsRule((p['n'] as num?)?.toInt() ?? 2),
    'must_contain': (p) => MustContainRule(p['letter'] as String? ?? 'R'),
  };

  static bool isRegistered(String id) => _factories.containsKey(id);

  static LevelRule fromSpec(RuleSpec spec) {
    final factory = _factories[spec.id];
    if (factory == null) {
      throw ArgumentError('Unknown rule id: ${spec.id}');
    }
    return factory(spec.params);
  }

  static List<LevelRule> fromSpecs(List<RuleSpec> specs) {
    return [for (final s in specs) fromSpec(s)];
  }
}

/// Evaluates a combined list of [LevelRule]s with logical-AND semantics.
class RuleSet {
  const RuleSet(this.rules);

  final List<LevelRule> rules;

  bool get allowDiagonals => !rules.any((r) => r.disablesDiagonals);

  int get maxWordLength {
    var cap = GameConfig.maxWordLength;
    for (final r in rules) {
      final ruleCap = r.maxWordLength;
      if (ruleCap != null && ruleCap < cap) {
        cap = ruleCap;
      }
    }
    return cap;
  }

  bool isTileRestricted(Tile tile, Board board) {
    for (final r in rules) {
      if (r.isTileRestricted(tile, board)) return true;
    }
    return false;
  }

  bool canExtend(List<Position> path, Position next, Board board) {
    for (final r in rules) {
      if (!r.canExtend(path, next, board)) return false;
    }
    return true;
  }

  /// Returns the first failing [LevelRule], or `null` if all rules pass.
  LevelRule? firstViolatedRule(String word) {
    for (final r in rules) {
      if (!r.isWordAllowed(word)) return r;
    }
    return null;
  }

  bool isWordAllowed(String word) => firstViolatedRule(word) == null;

  int adjustScore(String word, int score) {
    var s = score;
    for (final r in rules) {
      s = r.adjustScore(word, s);
    }
    return s;
  }
}
