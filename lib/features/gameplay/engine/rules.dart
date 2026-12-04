import '../models/models.dart';
import 'dictionary.dart';

/// Base interface for all TwistWord gameplay twist rules.
abstract class LevelRule {
  const LevelRule();

  String get id;
  String get title;
  String get description;
  String get validExample;
  String get invalidExample;

  /// Unique key including parameters for `seenRuleIntros` tracking.
  String get introKey => id;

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
  String get introKey => 'no_letter:$letter';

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
  String get introKey => 'min_length:$minLength';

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

class MaxLengthRule extends LevelRule {
  const MaxLengthRule(this.maxLength);

  final int maxLength;

  @override
  String get id => 'max_length';

  @override
  String get introKey => 'max_length:$maxLength';

  @override
  String get title => 'MAX LENGTH $maxLength';

  @override
  String get description => 'Words can be at most $maxLength letters long.';

  @override
  String get validExample => maxLength <= 4 ? 'STAR' : 'STONE';

  @override
  String get invalidExample => maxLength <= 4 ? 'STONE' : 'PLANET';

  @override
  int? get maxWordLength => maxLength;

  @override
  bool isWordAllowed(String word) => word.length <= maxLength;
}

class ExactLengthRule extends LevelRule {
  const ExactLengthRule(this.length);

  final int length;

  @override
  String get id => 'exact_length';

  @override
  String get introKey => 'exact_length:$length';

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
      'Each next letter must be in a strictly lower row than the previous.';

  @override
  String get validExample => 'STAR';

  @override
  String get invalidExample => 'STAR';

  @override
  bool canExtend(List<Position> path, Position next, Board board) {
    if (path.isEmpty) return true;
    return next.row > path.last.row;
  }
}

class RightwardOnlyRule extends LevelRule {
  const RightwardOnlyRule();

  @override
  String get id => 'rightward_only';

  @override
  String get title => 'RIGHTWARD ONLY';

  @override
  String get description =>
      'Each next letter must be in a strictly higher column to the right.';

  @override
  String get validExample => 'STAR';

  @override
  String get invalidExample => 'STAR';

  @override
  bool canExtend(List<Position> path, Position next, Board board) {
    if (path.isEmpty) return true;
    return next.col > path.last.col;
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
  String get validExample => 'STAR';

  @override
  String get invalidExample => 'STAR';

  @override
  bool get disablesDiagonals => true;
}

class StartOnEdgeRule extends LevelRule {
  const StartOnEdgeRule();

  @override
  String get id => 'start_on_edge';

  @override
  String get title => 'START ON EDGE';

  @override
  String get description =>
      'The first letter of every word must be on the outer border of the grid.';

  @override
  String get validExample => 'STAR';

  @override
  String get invalidExample => 'STAR';

  @override
  bool canExtend(List<Position> path, Position next, Board board) {
    if (path.isNotEmpty) return true;
    return next.row == 0 ||
        next.col == 0 ||
        next.row == board.rows - 1 ||
        next.col == board.cols - 1;
  }
}

class MinVowelsRule extends LevelRule {
  const MinVowelsRule(this.minVowels);

  final int minVowels;

  @override
  String get id => 'min_vowels';

  @override
  String get introKey => 'min_vowels:$minVowels';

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
  bool isWordAllowed(String word) => _countVowels(word) >= minVowels;
}

class MaxVowelsRule extends LevelRule {
  const MaxVowelsRule(this.maxVowels);

  final int maxVowels;

  @override
  String get id => 'max_vowels';

  @override
  String get introKey => 'max_vowels:$maxVowels';

  @override
  String get title =>
      'AT MOST $maxVowels ${maxVowels == 1 ? 'VOWEL' : 'VOWELS'}';

  @override
  String get description =>
      'Words can contain at most $maxVowels vowels (A, E, I, O, U).';

  @override
  String get validExample => 'STAR';

  @override
  String get invalidExample => 'AUDIO';

  @override
  bool isWordAllowed(String word) => _countVowels(word) <= maxVowels;
}

class MustContainRule extends LevelRule {
  MustContainRule(String letter) : letter = letter.toUpperCase();

  final String letter;

  @override
  String get id => 'must_contain';

  @override
  String get introKey => 'must_contain:$letter';

  @override
  String get title => 'MUST USE "$letter"';

  @override
  String get description => 'Every word must include the letter $letter.';

  @override
  String get validExample => '${letter}AT';

  @override
  String get invalidExample => 'WIND';

  @override
  bool isWordAllowed(String word) => word.toUpperCase().contains(letter);
}

class StartsWithRule extends LevelRule {
  StartsWithRule(String letter) : letter = letter.toUpperCase();

  final String letter;

  @override
  String get id => 'starts_with';

  @override
  String get introKey => 'starts_with:$letter';

  @override
  String get title => 'STARTS WITH "$letter"';

  @override
  String get description => 'Every word must start with the letter $letter.';

  @override
  String get validExample => '${letter}AR';

  @override
  String get invalidExample => 'WIND';

  @override
  bool isWordAllowed(String word) => word.toUpperCase().startsWith(letter);
}

class EndsWithRule extends LevelRule {
  EndsWithRule(String letter) : letter = letter.toUpperCase();

  final String letter;

  @override
  String get id => 'ends_with';

  @override
  String get introKey => 'ends_with:$letter';

  @override
  String get title => 'ENDS WITH "$letter"';

  @override
  String get description => 'Every word must end with the letter $letter.';

  @override
  String get validExample => 'CA$letter';

  @override
  String get invalidExample => 'WIND';

  @override
  bool isWordAllowed(String word) => word.toUpperCase().endsWith(letter);
}

class NoRepeatLettersRule extends LevelRule {
  const NoRepeatLettersRule();

  @override
  String get id => 'no_repeat_letters';

  @override
  String get title => 'NO REPEAT LETTERS';

  @override
  String get description => 'Every letter in the word must be different.';

  @override
  String get validExample => 'STAR';

  @override
  String get invalidExample => 'TREE';

  @override
  bool isWordAllowed(String word) {
    final upper = word.toUpperCase();
    final seen = <int>{};
    for (var i = 0; i < upper.length; i++) {
      if (!seen.add(upper.codeUnitAt(i))) return false;
    }
    return true;
  }
}

class DoubleLetterRule extends LevelRule {
  const DoubleLetterRule();

  @override
  String get id => 'double_letter';

  @override
  String get title => 'DOUBLE LETTER';

  @override
  String get description =>
      'Every word must contain two identical letters in a row.';

  @override
  String get validExample => 'TREE';

  @override
  String get invalidExample => 'STAR';

  @override
  bool isWordAllowed(String word) {
    final upper = word.toUpperCase();
    for (var i = 0; i + 1 < upper.length; i++) {
      if (upper.codeUnitAt(i) == upper.codeUnitAt(i + 1)) return true;
    }
    return false;
  }
}

int _countVowels(String word) {
  var count = 0;
  final upper = word.toUpperCase();
  for (var i = 0; i < upper.length; i++) {
    if (GameConfig.vowels.contains(upper[i])) count++;
  }
  return count;
}

/// Maps declarative [RuleSpec] entries into concrete [LevelRule] instances.
abstract final class RuleRegistry {
  static final Map<String, LevelRule Function(Map<String, dynamic>)>
  _factories = {
    'no_letter': (p) => NoLetterRule(p['letter'] as String? ?? 'E'),
    'min_length': (p) => MinLengthRule((p['n'] as num?)?.toInt() ?? 4),
    'max_length': (p) => MaxLengthRule((p['n'] as num?)?.toInt() ?? 5),
    'exact_length': (p) => ExactLengthRule((p['n'] as num?)?.toInt() ?? 5),
    'min_vowels': (p) => MinVowelsRule((p['n'] as num?)?.toInt() ?? 2),
    'max_vowels': (p) => MaxVowelsRule((p['n'] as num?)?.toInt() ?? 1),
    'must_contain': (p) => MustContainRule(p['letter'] as String? ?? 'R'),
    'starts_with': (p) => StartsWithRule(p['letter'] as String? ?? 'S'),
    'ends_with': (p) => EndsWithRule(p['letter'] as String? ?? 'E'),
    'no_repeat_letters': (_) => const NoRepeatLettersRule(),
    'double_letter': (_) => const DoubleLetterRule(),
    'downward_only': (_) => const DownwardOnlyRule(),
    'rightward_only': (_) => const RightwardOnlyRule(),
    'no_diagonal': (_) => const NoDiagonalRule(),
    'start_on_edge': (_) => const StartOnEdgeRule(),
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

  /// Verifies that the rules in this set have no logical contradictions,
  /// can be planted on a [gridSize]x[gridSize] board, and have enough valid
  /// words in [dictionary].
  bool isSatisfiable(
    Dictionary dictionary, {
    int gridSize = GameConfig.defaultGridSize,
    int minRequiredWords = 10,
  }) {
    var minLen = GameConfig.minWordLength;
    var maxLen = maxWordLength;
    var minVowels = 0;
    var maxVowels = GameConfig.maxWordLength;
    var hasDouble = false;
    var hasNoRepeat = false;
    var hasDown = false;
    var hasRight = false;
    var hasNoDiag = false;
    final restricted = <String>{};
    final required = <String>{};
    String? startsWith;
    String? endsWith;

    for (final r in rules) {
      switch (r) {
        case MinLengthRule(:final minLength):
          if (minLength > minLen) minLen = minLength;
        case MaxLengthRule(:final maxLength):
          if (maxLength < maxLen) maxLen = maxLength;
        case ExactLengthRule(:final length):
          if (length > minLen) minLen = length;
          if (length < maxLen) maxLen = length;
        case MinVowelsRule(minVowels: final v):
          if (v > minVowels) minVowels = v;
        case MaxVowelsRule(maxVowels: final v):
          if (v < maxVowels) maxVowels = v;
        case NoLetterRule(:final letter):
          restricted.add(letter);
        case MustContainRule(:final letter):
          required.add(letter);
        case StartsWithRule(:final letter):
          if (startsWith != null && startsWith != letter) return false;
          startsWith = letter;
          required.add(letter);
        case EndsWithRule(:final letter):
          if (endsWith != null && endsWith != letter) return false;
          endsWith = letter;
          required.add(letter);
        case DoubleLetterRule():
          hasDouble = true;
        case NoRepeatLettersRule():
          hasNoRepeat = true;
        case DownwardOnlyRule():
          hasDown = true;
          if (gridSize < maxLen) maxLen = gridSize;
        case RightwardOnlyRule():
          hasRight = true;
          if (gridSize < maxLen) maxLen = gridSize;
        case NoDiagonalRule():
          hasNoDiag = true;
      }
    }

    if (minLen > maxLen) return false;
    if (minVowels > maxVowels) return false;
    if (minVowels > maxLen) return false;
    if (hasDouble && hasNoRepeat) return false;
    if (hasDown && hasRight && hasNoDiag) return false;
    if (restricted.intersection(required).isNotEmpty) return false;

    var count = 0;
    for (final w in dictionary.words) {
      if (w.length < minLen || w.length > maxLen) continue;
      if (isWordAllowed(w)) {
        count++;
        if (count >= minRequiredWords) return true;
      }
    }
    return false;
  }
}
