import 'package:equatable/equatable.dart';

import '../models/models.dart';
import 'dictionary.dart';
import 'rules.dart';
import 'scoring.dart';
import 'selection_logic.dart';

/// Live validity state of the player's currently selected tile path.
enum WordValidityStatus {
  empty,
  tooShort,
  neutral,
  valid,
  alreadyFound,
  ruleBroken,
  deadEnd,
}

/// Result of synchronous O(length) word validity evaluation.
class WordValidityResult extends Equatable {
  const WordValidityResult({
    required this.status,
    this.potentialScore = 0,
    this.violatedRuleTitle,
  });

  final WordValidityStatus status;
  final int potentialScore;
  final String? violatedRuleTitle;

  bool get isSubmitEnabled => status == WordValidityStatus.valid;

  @override
  List<Object?> get props => [status, potentialScore, violatedRuleTitle];
}

/// Evaluates the live validity of a selected path in O(length) time
/// using the [Dictionary] trie, active [RuleSet], and board adjacency.
abstract final class WordValidityEvaluator {
  static WordValidityResult evaluate({
    required List<Position> path,
    required Board board,
    required RuleSet rules,
    required Dictionary dictionary,
    required Iterable<String> foundWords,
  }) {
    if (path.isEmpty) {
      return const WordValidityResult(status: WordValidityStatus.empty);
    }

    final word = SelectionLogic.wordFromPath(path, board);

    // Check prefix-irreversible rule violations first (forbidden letter, max length).
    final prefixViolation = _firstPrefixRuleViolation(word, rules);
    if (prefixViolation != null) {
      return WordValidityResult(
        status: WordValidityStatus.ruleBroken,
        violatedRuleTitle: prefixViolation.title,
      );
    }

    final hasPrefix = dictionary.hasPrefix(word);
    if (!hasPrefix) {
      return const WordValidityResult(status: WordValidityStatus.deadEnd);
    }

    final canExtendFurther = _hasValidExtension(
      path: path,
      word: word,
      board: board,
      rules: rules,
      dictionary: dictionary,
    );

    if (word.length < GameConfig.minWordLength) {
      if (!canExtendFurther) {
        return const WordValidityResult(status: WordValidityStatus.deadEnd);
      }
      return const WordValidityResult(status: WordValidityStatus.tooShort);
    }

    if (dictionary.contains(word)) {
      if (foundWords.contains(word)) {
        return const WordValidityResult(
          status: WordValidityStatus.alreadyFound,
        );
      }

      final violated = rules.firstViolatedRule(word);
      if (violated != null) {
        // If a rule like MinLength/ExactLength/MustEndIn isn't met yet, allow
        // continuing if a valid neighbor can extend this prefix.
        if (canExtendFurther && !_isIrreversibleViolation(violated, word)) {
          return const WordValidityResult(status: WordValidityStatus.neutral);
        }
        return WordValidityResult(
          status: WordValidityStatus.ruleBroken,
          violatedRuleTitle: violated.title,
        );
      }

      return WordValidityResult(
        status: WordValidityStatus.valid,
        potentialScore: Scoring.scorePath(path, board, rules: rules),
      );
    }

    if (canExtendFurther) {
      return const WordValidityResult(status: WordValidityStatus.neutral);
    }
    return const WordValidityResult(status: WordValidityStatus.deadEnd);
  }

  static LevelRule? _firstPrefixRuleViolation(String word, RuleSet rules) {
    if (word.length > rules.maxWordLength) {
      for (final r in rules.rules) {
        if (r.maxWordLength != null && word.length > r.maxWordLength!) {
          return r;
        }
      }
    }
    for (final r in rules.rules) {
      if (r is NoLetterRule && !r.isWordAllowed(word)) {
        return r;
      }
      if (r is StartsWithRule && !r.isWordAllowed(word)) {
        return r;
      }
      if (r is MaxVowelsRule && !r.isWordAllowed(word)) {
        return r;
      }
      if (r is NoRepeatLettersRule && !r.isWordAllowed(word)) {
        return r;
      }
    }
    return null;
  }

  static bool _isIrreversibleViolation(LevelRule rule, String word) {
    if (rule is NoLetterRule ||
        rule is StartsWithRule ||
        rule is MaxVowelsRule ||
        rule is NoRepeatLettersRule) {
      return true;
    }
    if (rule.maxWordLength != null && word.length >= rule.maxWordLength!) {
      return true;
    }
    return false;
  }

  static bool _hasValidExtension({
    required List<Position> path,
    required String word,
    required Board board,
    required RuleSet rules,
    required Dictionary dictionary,
  }) {
    if (word.length >= rules.maxWordLength) return false;

    final last = path.last;
    final used = path.toSet();
    final allowDiagonals = rules.allowDiagonals;

    // Walk trie node for current word once in O(length).
    var node = dictionary.root;
    for (var i = 0; i < word.length; i++) {
      final next = node.childForCodeUnit(word.codeUnitAt(i));
      if (next == null) return false;
      node = next;
    }

    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        if (!allowDiagonals && dr != 0 && dc != 0) continue;
        final np = Position(last.row + dr, last.col + dc);
        if (!board.inBounds(np) || used.contains(np)) continue;
        final tile = board.tileAt(np);
        if (tile == null ||
            tile.struck ||
            rules.isTileRestricted(tile, board)) {
          continue;
        }
        if (!rules.canExtend(path, np, board)) continue;

        final cu = tile.letter.toUpperCase().codeUnitAt(0);
        if (node.childForCodeUnit(cu) != null) {
          return true;
        }
      }
    }
    return false;
  }
}
