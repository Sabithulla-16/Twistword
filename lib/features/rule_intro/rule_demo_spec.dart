import 'dart:convert';

import '../gameplay/engine/dictionary.dart';
import '../gameplay/engine/rules.dart';
import '../gameplay/models/models.dart';

/// Visual cue style for each rule type in RuleDemo.
enum RuleDemoVisual {
  noLetter,
  lengthCounter,
  vowelCounter,
  letterGlow,
  repeatFlash,
  doubleLink,
  directionDown,
  directionRight,
  noDiagonal,
  startOnEdge,
  combined,
}

/// Deterministic mini-grid scenario for demonstrating a [LevelRule] or combo.
class RuleDemoSpec {
  const RuleDemoSpec({
    required this.grid,
    required this.allowedWord,
    required this.allowedPath,
    required this.disallowedWord,
    required this.disallowedPath,
    required this.visual,
    required this.allowedCaption,
    required this.disallowedCaption,
    this.highlightLetter,
    this.restrictedLetter,
    this.targetCount,
    this.violatedRuleTitle,
  });

  final List<List<String>> grid;
  final String allowedWord;
  final List<Position> allowedPath;
  final String disallowedWord;
  final List<Position> disallowedPath;
  final RuleDemoVisual visual;
  final String allowedCaption;
  final String disallowedCaption;
  final String? highlightLetter;
  final String? restrictedLetter;
  final int? targetCount;
  final String? violatedRuleTitle;

  Map<String, dynamic> toJson() => {
    'grid': grid,
    'allowedWord': allowedWord,
    'allowedPath': [
      for (final p in allowedPath) [p.row, p.col],
    ],
    'disallowedWord': disallowedWord,
    'disallowedPath': [
      for (final p in disallowedPath) [p.row, p.col],
    ],
    'visual': visual.name,
    'allowedCaption': allowedCaption,
    'disallowedCaption': disallowedCaption,
    if (highlightLetter != null) 'highlightLetter': highlightLetter,
    if (restrictedLetter != null) 'restrictedLetter': restrictedLetter,
    if (targetCount != null) 'targetCount': targetCount,
    if (violatedRuleTitle != null) 'violatedRuleTitle': violatedRuleTitle,
  };

  factory RuleDemoSpec.fromJson(Map<String, dynamic> json) {
    List<Position> parsePath(dynamic raw) {
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (item is List && item.length >= 2)
            Position((item[0] as num).toInt(), (item[1] as num).toInt()),
      ];
    }

    final rawGrid = json['grid'] as List<dynamic>? ?? const [];
    final grid = [
      for (final row in rawGrid)
        [for (final cell in (row as List<dynamic>)) cell as String],
    ];
    final visualName = json['visual'] as String? ?? 'combined';
    final visual = RuleDemoVisual.values.firstWhere(
      (v) => v.name == visualName,
      orElse: () => RuleDemoVisual.combined,
    );
    return RuleDemoSpec(
      grid: grid,
      allowedWord: json['allowedWord'] as String? ?? '',
      allowedPath: parsePath(json['allowedPath']),
      disallowedWord: json['disallowedWord'] as String? ?? '',
      disallowedPath: parsePath(json['disallowedPath']),
      visual: visual,
      allowedCaption: json['allowedCaption'] as String? ?? '',
      disallowedCaption: json['disallowedCaption'] as String? ?? '',
      highlightLetter: json['highlightLetter'] as String?,
      restrictedLetter: json['restrictedLetter'] as String?,
      targetCount: (json['targetCount'] as num?)?.toInt(),
      violatedRuleTitle: json['violatedRuleTitle'] as String?,
    );
  }

  static const List<String> _fallbackCommonWords = [
    'STAR',
    'STONE',
    'TREE',
    'WIND',
    'RAIN',
    'PLAY',
    'BOOK',
    'MOON',
    'CAT',
    'DOG',
    'SUN',
    'AUDIO',
    'BALL',
    'FAST',
    'PLANET',
    'BRIGHT',
    'APPLE',
    'GREEN',
    'LAMP',
    'MIST',
    'SAND',
    'FIRE',
    'GOLD',
    'IRON',
    'JUMP',
    'KEEP',
    'LOOK',
    'MIND',
    'NOTE',
    'OPEN',
    'RING',
    'SHIP',
    'TIME',
    'WORK',
  ];

  static Iterable<String> _wordPool(Dictionary? dict) =>
      (dict != null && dict.commonWords.isNotEmpty)
      ? dict.commonWords
      : _fallbackCommonWords;

  /// Picks deterministic allowed & disallowed words from [dict] for [rule].
  factory RuleDemoSpec.forRule(LevelRule rule, Dictionary? dict) {
    final curated = RuleDemoRegistry.singleFor(rule.introKey);
    if (curated != null) return curated;
    return buildForRule(rule, dict);
  }

  /// Builds a curated demo layout from [dict] for [rule] with zero filler tiles.
  static RuleDemoSpec buildForRule(LevelRule rule, Dictionary? dict) {
    final pool = _wordPool(dict);

    String pickAllowed({int minLen = 3, int maxLen = 6}) {
      for (final w in pool) {
        if (w.length >= minLen && w.length <= maxLen && rule.isWordAllowed(w)) {
          return w;
        }
      }
      return rule.validExample;
    }

    String pickDisallowed({int minLen = 3, int maxLen = 6}) {
      for (final w in pool) {
        if (w.length >= minLen &&
            w.length <= maxLen &&
            !rule.isWordAllowed(w)) {
          return w;
        }
      }
      return rule.invalidExample;
    }

    switch (rule) {
      case DownwardOnlyRule():
        final word = pickAllowed(minLen: 4, maxLen: 4);
        final grid = _emptyGrid();
        const goodPath = [
          Position(0, 0),
          Position(1, 0),
          Position(2, 1),
          Position(3, 1),
        ];
        const badPath = [
          Position(0, 2),
          Position(0, 3),
          Position(1, 3),
          Position(2, 3),
        ];
        _stamp(grid, badPath, word);
        _stamp(grid, goodPath, word);
        return RuleDemoSpec(
          grid: grid,
          allowedWord: word,
          allowedPath: goodPath,
          disallowedWord: word,
          disallowedPath: badPath,
          visual: RuleDemoVisual.directionDown,
          allowedCaption: '$word moves strictly downward — Allowed',
          disallowedCaption: 'Moving sideways is blocked — Not allowed',
        );

      case RightwardOnlyRule():
        final word = pickAllowed(minLen: 4, maxLen: 4);
        final grid = _emptyGrid();
        const goodPath = [
          Position(0, 0),
          Position(0, 1),
          Position(1, 2),
          Position(1, 3),
        ];
        const badPath = [
          Position(2, 0),
          Position(2, 1),
          Position(3, 1),
          Position(3, 0),
        ];
        _stamp(grid, badPath, word);
        _stamp(grid, goodPath, word);
        return RuleDemoSpec(
          grid: grid,
          allowedWord: word,
          allowedPath: goodPath,
          disallowedWord: word,
          disallowedPath: badPath,
          visual: RuleDemoVisual.directionRight,
          allowedCaption: '$word moves strictly rightward — Allowed',
          disallowedCaption: 'Moving without stepping right — Not allowed',
        );

      case NoDiagonalRule():
        final word = pickAllowed(minLen: 4, maxLen: 4);
        final grid = _emptyGrid();
        const goodPath = [
          Position(0, 0),
          Position(0, 1),
          Position(1, 1),
          Position(1, 2),
        ];
        const badPath = [
          Position(2, 0),
          Position(3, 1),
          Position(3, 2),
          Position(3, 3),
        ];
        _stamp(grid, badPath, word);
        _stamp(grid, goodPath, word);
        return RuleDemoSpec(
          grid: grid,
          allowedWord: word,
          allowedPath: goodPath,
          disallowedWord: word,
          disallowedPath: badPath,
          visual: RuleDemoVisual.noDiagonal,
          allowedCaption: '$word uses 4-way steps — Allowed',
          disallowedCaption: 'Diagonal step blocked — Not allowed',
        );

      case StartOnEdgeRule():
        final word = pickAllowed(minLen: 4, maxLen: 4);
        final grid = _emptyGrid();
        const goodPath = [
          Position(0, 0),
          Position(0, 1),
          Position(0, 2),
          Position(0, 3),
        ];
        const badPath = [
          Position(2, 1),
          Position(2, 2),
          Position(3, 2),
          Position(3, 1),
        ];
        _stamp(grid, badPath, word);
        _stamp(grid, goodPath, word);
        return RuleDemoSpec(
          grid: grid,
          allowedWord: word,
          allowedPath: goodPath,
          disallowedWord: word,
          disallowedPath: badPath,
          visual: RuleDemoVisual.startOnEdge,
          allowedCaption: '$word starts on the outer edge — Allowed',
          disallowedCaption: 'Starting in the center — Not allowed',
        );

      case NoLetterRule(:final letter):
        final allowed = pickAllowed(minLen: 4, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 4, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.noLetter,
          restrictedLetter: letter,
          allowedCaption: '$allowed has no $letter — Allowed',
          disallowedCaption: '$disallowed uses $letter — Not allowed',
        );

      case MinLengthRule(:final minLength):
      case MaxLengthRule(maxLength: final minLength):
      case ExactLengthRule(length: final minLength):
        final allowed = pickAllowed(minLen: 3, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 3, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.lengthCounter,
          targetCount: minLength,
          allowedCaption: '$allowed (${allowed.length} letters) — Allowed',
          disallowedCaption:
              '$disallowed (${disallowed.length} letters) — Not allowed',
        );

      case MinVowelsRule(:final minVowels):
      case MaxVowelsRule(maxVowels: final minVowels):
        final allowed = pickAllowed(minLen: 4, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 3, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.vowelCounter,
          targetCount: minVowels,
          allowedCaption: '$allowed meets vowel rule — Allowed',
          disallowedCaption: '$disallowed breaks vowel rule — Not allowed',
        );

      case MustContainRule(:final letter):
      case StartsWithRule(:final letter):
      case EndsWithRule(:final letter):
        final allowed = pickAllowed(minLen: 4, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 4, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.letterGlow,
          highlightLetter: letter,
          allowedCaption: '$allowed uses $letter properly — Allowed',
          disallowedCaption: '$disallowed misses $letter — Not allowed',
        );

      case NoRepeatLettersRule():
        final allowed = pickAllowed(minLen: 4, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 4, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.repeatFlash,
          allowedCaption: '$allowed has all unique letters — Allowed',
          disallowedCaption: '$disallowed repeats a letter — Not allowed',
        );

      case DoubleLetterRule():
        final allowed = pickAllowed(minLen: 4, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 4, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.doubleLink,
          allowedCaption: '$allowed has a double letter — Allowed',
          disallowedCaption: '$disallowed has no double letter — Not allowed',
        );

      default:
        final allowed = pickAllowed(minLen: 4, maxLen: 5);
        final disallowed = pickDisallowed(minLen: 4, maxLen: 5);
        final grid = _buildTwoWordGrid(allowed, disallowed);
        return RuleDemoSpec(
          grid: grid.grid,
          allowedWord: allowed,
          allowedPath: grid.pathA,
          disallowedWord: disallowed,
          disallowedPath: grid.pathB,
          visual: RuleDemoVisual.combined,
          allowedCaption: '$allowed — Allowed',
          disallowedCaption: '$disallowed — Not allowed',
        );
    }
  }

  /// Combined demo for a multi-rule level: one word passing all rules, one
  /// word breaking a single named rule.
  factory RuleDemoSpec.forRuleSet(List<LevelRule> rules, Dictionary? dict) {
    if (rules.length <= 1 && rules.isNotEmpty) {
      return RuleDemoSpec.forRule(rules.first, dict);
    }
    final curated = RuleDemoRegistry.comboFor(rules);
    if (curated != null) return curated;
    return buildForRuleSet(rules, dict);
  }

  /// Builds a combined demo layout from [dict] with zero filler tiles.
  static RuleDemoSpec buildForRuleSet(List<LevelRule> rules, Dictionary? dict) {
    if (rules.length <= 1 && rules.isNotEmpty) {
      return buildForRule(rules.first, dict);
    }
    final ruleSet = RuleSet(rules);
    final pool = _wordPool(dict);

    final hasDownward = rules.any((r) => r is DownwardOnlyRule);
    final hasRightward = rules.any((r) => r is RightwardOnlyRule);
    final hasStartOnEdge = rules.any((r) => r is StartOnEdgeRule);
    final hasNoDiagonal = rules.any((r) => r is NoDiagonalRule);
    final maxLen =
        (hasDownward || hasRightward || hasStartOnEdge || hasNoDiagonal)
        ? 4
        : 5;
    final minLen = (hasDownward || hasRightward) ? 4 : 3;

    String allowed = 'STAR';
    for (final w in pool) {
      if (w.length >= minLen &&
          w.length <= maxLen &&
          ruleSet.isWordAllowed(w)) {
        allowed = w;
        break;
      }
    }

    String disallowed = 'TREE';
    String brokenTitle = rules.isNotEmpty ? rules.first.title : 'Rule';
    var foundSingle = false;
    for (final w in pool) {
      if (w.length >= minLen && w.length <= maxLen) {
        final violated = [
          for (final r in rules)
            if (!r.isWordAllowed(w)) r,
        ];
        if (violated.length == 1) {
          disallowed = w;
          brokenTitle = violated.first.title;
          foundSingle = true;
          break;
        }
      }
    }
    if (!foundSingle) {
      for (final w in pool) {
        if (w.length >= minLen && w.length <= maxLen) {
          final v = ruleSet.firstViolatedRule(w);
          if (v != null) {
            disallowed = w;
            brokenTitle = v.title;
            break;
          }
        }
      }
    }

    final restricted = [
      for (final r in rules)
        if (r is NoLetterRule) r.letter,
    ];
    final ({
      List<List<String>> grid,
      List<Position> pathA,
      List<Position> pathB,
    })
    twoGrid;
    if (hasDownward) {
      final grid = _emptyGrid();
      const pathA = [
        Position(0, 0),
        Position(1, 0),
        Position(2, 0),
        Position(3, 0),
      ];
      const pathB = [
        Position(0, 2),
        Position(0, 3),
        Position(1, 3),
        Position(2, 3),
      ];
      _stamp(grid, pathA, allowed);
      _stamp(grid, pathB, disallowed);
      twoGrid = (grid: grid, pathA: pathA, pathB: pathB);
    } else if (hasRightward) {
      final grid = _emptyGrid();
      const pathA = [
        Position(0, 0),
        Position(0, 1),
        Position(0, 2),
        Position(0, 3),
      ];
      const pathB = [
        Position(2, 0),
        Position(2, 1),
        Position(3, 1),
        Position(3, 0),
      ];
      _stamp(grid, pathA, allowed);
      _stamp(grid, pathB, disallowed);
      twoGrid = (grid: grid, pathA: pathA, pathB: pathB);
    } else if (rules.any((r) => r is StartOnEdgeRule)) {
      final grid = _emptyGrid();
      const rowPathsA = [
        Position(0, 0),
        Position(0, 1),
        Position(0, 2),
        Position(0, 3),
        Position(1, 3),
        Position(1, 2),
      ];
      const badInterior = [
        Position(2, 1),
        Position(2, 2),
        Position(3, 2),
        Position(3, 1),
      ];
      final pathA = rowPathsA.take(allowed.length.clamp(1, 6)).toList();
      final disWord = foundSingle ? disallowed : allowed;
      final pathB = badInterior.take(disWord.length.clamp(1, 4)).toList();
      _stamp(grid, pathA, allowed);
      _stamp(grid, pathB, disWord);
      disallowed = disWord;
      if (!foundSingle) {
        brokenTitle = rules.firstWhere((r) => r is StartOnEdgeRule).title;
      }
      twoGrid = (grid: grid, pathA: pathA, pathB: pathB);
    } else if (rules.any((r) => r is NoDiagonalRule)) {
      final grid = _emptyGrid();
      const rowPathsA = [
        Position(0, 0),
        Position(0, 1),
        Position(0, 2),
        Position(0, 3),
        Position(1, 3),
        Position(1, 2),
      ];
      const badDiag = [
        Position(2, 0),
        Position(3, 1),
        Position(3, 2),
        Position(3, 3),
      ];
      final pathA = rowPathsA.take(allowed.length.clamp(1, 6)).toList();
      final disWord = foundSingle ? disallowed : allowed;
      final pathB = badDiag.take(disWord.length.clamp(1, 4)).toList();
      _stamp(grid, pathA, allowed);
      _stamp(grid, pathB, disWord);
      disallowed = disWord;
      if (!foundSingle) {
        brokenTitle = rules.firstWhere((r) => r is NoDiagonalRule).title;
      }
      twoGrid = (grid: grid, pathA: pathA, pathB: pathB);
    } else {
      twoGrid = _buildTwoWordGrid(allowed, disallowed);
    }

    return RuleDemoSpec(
      grid: twoGrid.grid,
      allowedWord: allowed,
      allowedPath: twoGrid.pathA,
      disallowedWord: disallowed,
      disallowedPath: twoGrid.pathB,
      visual: RuleDemoVisual.combined,
      restrictedLetter: restricted.isEmpty ? null : restricted.first,
      violatedRuleTitle: brokenTitle,
      allowedCaption: '$allowed satisfies all rules — Allowed',
      disallowedCaption: '$disallowed breaks $brokenTitle — Not allowed',
    );
  }

  static List<List<String>> _emptyGrid() =>
      List.generate(4, (_) => List.filled(4, ''));

  static void _stamp(
    List<List<String>> grid,
    List<Position> path,
    String word,
  ) {
    for (var i = 0; i < path.length && i < word.length; i++) {
      grid[path[i].row][path[i].col] = word[i];
    }
  }

  static ({List<List<String>> grid, List<Position> pathA, List<Position> pathB})
  _buildTwoWordGrid(String wordA, String wordB) {
    final grid = _emptyGrid();
    const rowPathsA = [
      Position(0, 0),
      Position(0, 1),
      Position(0, 2),
      Position(0, 3),
      Position(1, 3),
      Position(1, 2),
    ];
    const rowPathsB = [
      Position(2, 0),
      Position(2, 1),
      Position(2, 2),
      Position(2, 3),
      Position(3, 3),
      Position(3, 2),
    ];
    final pathA = rowPathsA.take(wordA.length.clamp(1, 6)).toList();
    final pathB = rowPathsB.take(wordB.length.clamp(1, 6)).toList();
    _stamp(grid, pathA, wordA);
    _stamp(grid, pathB, wordB);
    return (grid: grid, pathA: pathA, pathB: pathB);
  }
}

/// In-memory cache of curated rule-demo layouts loaded from
/// `assets/rule_demos/demos.json`.
abstract final class RuleDemoRegistry {
  static Map<String, RuleDemoSpec> _single = const {};
  static Map<String, RuleDemoSpec> _combos = const {};

  static bool get isLoaded => _single.isNotEmpty;

  static String comboKey(List<LevelRule> rules) {
    final keys = [for (final r in rules) r.introKey]..sort();
    return keys.join('+');
  }

  static RuleDemoSpec? singleFor(String introKey) => _single[introKey];

  static RuleDemoSpec? comboFor(List<LevelRule> rules) =>
      _combos[comboKey(rules)];

  static void loadFromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final rawSingle = decoded['single'] as Map<String, dynamic>? ?? const {};
    final rawCombos = decoded['combos'] as Map<String, dynamic>? ?? const {};
    _single = {
      for (final e in rawSingle.entries)
        e.key: RuleDemoSpec.fromJson(e.value as Map<String, dynamic>),
    };
    _combos = {
      for (final e in rawCombos.entries)
        e.key: RuleDemoSpec.fromJson(e.value as Map<String, dynamic>),
    };
  }
}
