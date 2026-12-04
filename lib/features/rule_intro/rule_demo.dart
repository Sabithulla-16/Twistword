import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/letter_tile.dart';
import '../gameplay/engine/dictionary.dart';
import '../gameplay/engine/rules.dart';
import '../gameplay/models/models.dart';

/// Visual cue style for each rule type in [RuleDemo].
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

    // Path-based rules use 4-letter valid words on contrasting 4x4 paths.
    switch (rule) {
      case DownwardOnlyRule():
        final word = pickAllowed(minLen: 4, maxLen: 4);
        final grid = _emptyGrid();
        const goodPath = [
          Position(0, 1),
          Position(1, 1),
          Position(2, 2),
          Position(3, 2),
        ];
        const badPath = [
          Position(0, 0),
          Position(0, 1),
          Position(0, 2),
          Position(0, 3),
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
          Position(1, 0),
          Position(1, 1),
          Position(2, 2),
          Position(2, 3),
        ];
        const badPath = [
          Position(0, 2),
          Position(1, 2),
          Position(2, 2),
          Position(3, 2),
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
          Position(2, 2),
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
          Position(1, 1),
          Position(1, 2),
          Position(2, 2),
          Position(2, 1),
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
        final grid = _buildTwoWordGrid(allowed, disallowed, restricted: letter);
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
    final ruleSet = RuleSet(rules);
    final pool = _wordPool(dict);

    String allowed = 'STAR';
    for (final w in pool) {
      if (w.length >= 3 && w.length <= 5 && ruleSet.isWordAllowed(w)) {
        allowed = w;
        break;
      }
    }

    String disallowed = 'TREE';
    String brokenTitle = rules.isNotEmpty ? rules.first.title : 'Rule';
    for (final w in pool) {
      if (w.length >= 3 && w.length <= 5) {
        final v = ruleSet.firstViolatedRule(w);
        if (v != null) {
          disallowed = w;
          brokenTitle = v.title;
          break;
        }
      }
    }

    final restricted = [
      for (final r in rules)
        if (r is NoLetterRule) r.letter,
    ];
    final twoGrid = _buildTwoWordGrid(
      allowed,
      disallowed,
      restricted: restricted.isEmpty ? null : restricted.first,
    );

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

  static List<List<String>> _emptyGrid() => [
    ['M', 'N', 'P', 'L'],
    ['R', 'S', 'T', 'D'],
    ['C', 'O', 'A', 'K'],
    ['W', 'I', 'G', 'H'],
  ];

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
  _buildTwoWordGrid(String wordA, String wordB, {String? restricted}) {
    final grid = _emptyGrid();
    if (restricted != null) {
      for (var r = 0; r < 4; r++) {
        for (var c = 0; c < 4; c++) {
          if (grid[r][c] == restricted) {
            grid[r][c] = restricted == 'M' ? 'N' : 'M';
          }
        }
      }
    }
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

/// Looping animated (or static under reduced motion) rule demonstration widget.
class RuleDemo extends StatefulWidget {
  const RuleDemo({super.key, required this.spec});

  final RuleDemoSpec spec;

  @override
  State<RuleDemo> createState() => _RuleDemoState();
}

class _RuleDemoState extends State<RuleDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      return _buildFrame(context, 0.85, isReducedMotion: true);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _buildFrame(context, _controller.value),
    );
  }

  Widget _buildFrame(
    BuildContext context,
    double t, {
    bool isReducedMotion = false,
  }) {
    final c = context.twistColors;
    final spec = widget.spec;

    // 0.0..0.46 = Not Allowed attempt, 0.50..0.96 = Allowed attempt
    final isAllowedPhase = isReducedMotion || t >= 0.48;
    final activePath = isAllowedPhase ? spec.allowedPath : spec.disallowedPath;
    final activeWord = isAllowedPhase ? spec.allowedWord : spec.disallowedWord;
    final phaseProgress = isReducedMotion
        ? 1.0
        : isAllowedPhase
        ? ((t - 0.50) / 0.34).clamp(0.0, 1.0)
        : ((t - 0.02) / 0.34).clamp(0.0, 1.0);
    final showVerdict =
        isReducedMotion ||
        (isAllowedPhase ? t >= 0.84 : (t >= 0.36 && t < 0.48));

    final visibleSteps = (phaseProgress * activePath.length).ceil().clamp(
      0,
      activePath.length,
    );
    final selectedSet = activePath.take(visibleSteps).toSet();
    final cursorPos = visibleSteps > 0 ? activePath[visibleSteps - 1] : null;

    // Gentle shake during rejected verdict
    final shakeDx = (!isAllowedPhase && showVerdict && !isReducedMotion)
        ? math.sin((t - 0.36) * 80) * 4.0
        : 0.0;

    const tileSize = 36.0;
    const gap = 4.0;
    const stride = tileSize + gap;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppRadius.lgAll,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Rule-specific live badge (counters / direction / edge / double)
              _buildCueBadge(
                context,
                activeWord.substring(0, visibleSteps),
                isAllowedPhase,
                showVerdict,
              ),
              const SizedBox(height: AppSpacing.xs),
              Transform.translate(
                offset: Offset(shakeDx, 0),
                child: SizedBox(
                  width: 4 * tileSize + 3 * gap,
                  height: 4 * tileSize + 3 * gap,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var r = 0; r < 4; r++)
                        for (var col = 0; col < 4; col++)
                          Positioned(
                            left: col * stride,
                            top: r * stride,
                            child: _buildTile(
                              context,
                              r,
                              col,
                              tileSize,
                              selectedSet,
                              isAllowedPhase,
                              showVerdict,
                            ),
                          ),
                      if (cursorPos != null && !isReducedMotion)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 140),
                          left: cursorPos.col * stride + tileSize * 0.55,
                          top: cursorPos.row * stride + tileSize * 0.55,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: c.card.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.touch_app_rounded,
                                size: 16,
                                color: c.accent,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              // Verdict chip
              AnimatedOpacity(
                opacity: showVerdict ? 1.0 : 0.75,
                duration: const Duration(milliseconds: 140),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: showVerdict
                        ? (isAllowedPhase
                              ? c.completed
                              : c.error.withValues(alpha: 0.16))
                        : c.card,
                    borderRadius: AppRadius.fullAll,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        showVerdict
                            ? (isAllowedPhase
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded)
                            : Icons.spellcheck_rounded,
                        size: 15,
                        color: showVerdict
                            ? (isAllowedPhase ? c.success : c.error)
                            : c.muted,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          showVerdict
                              ? (isAllowedPhase
                                    ? spec.allowedCaption
                                    : spec.disallowedCaption)
                              : activeWord.substring(0, visibleSteps),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSm.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: showVerdict
                                ? (isAllowedPhase ? c.success : c.error)
                                : c.onCard,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCueBadge(
    BuildContext context,
    String partial,
    bool isAllowedPhase,
    bool showVerdict,
  ) {
    final c = context.twistColors;
    final spec = widget.spec;

    final (IconData icon, String label) = switch (spec.visual) {
      RuleDemoVisual.lengthCounter => (
        Icons.straighten_rounded,
        'Length: ${partial.length} (target ${spec.targetCount ?? 4})',
      ),
      RuleDemoVisual.vowelCounter => (
        Icons.record_voice_over_rounded,
        'Vowels: ${_vowelCount(partial)} (limit ${spec.targetCount ?? 2})',
      ),
      RuleDemoVisual.directionDown => (
        Icons.south_rounded,
        'Step strictly downward',
      ),
      RuleDemoVisual.directionRight => (
        Icons.east_rounded,
        'Step strictly rightward',
      ),
      RuleDemoVisual.noDiagonal => (Icons.close_rounded, 'No diagonal steps'),
      RuleDemoVisual.startOnEdge => (
        Icons.border_outer_rounded,
        'Start on outer border',
      ),
      RuleDemoVisual.doubleLink => (
        Icons.link_rounded,
        'Pair two identical letters',
      ),
      RuleDemoVisual.repeatFlash => (
        Icons.looks_one_rounded,
        'All letters must be unique',
      ),
      RuleDemoVisual.letterGlow => (
        Icons.star_outline_rounded,
        'Required letter: ${spec.highlightLetter ?? ''}',
      ),
      RuleDemoVisual.noLetter => (
        Icons.block_rounded,
        'Banned letter: ${spec.restrictedLetter ?? ''}',
      ),
      RuleDemoVisual.combined => (
        Icons.layers_rounded,
        spec.violatedRuleTitle != null && !isAllowedPhase && showVerdict
            ? 'Broken: ${spec.violatedRuleTitle}'
            : 'All active rules apply',
      ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c.primary),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.labelSm.copyWith(
            fontSize: 11,
            color: c.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context,
    int r,
    int col,
    double tileSize,
    Set<Position> selectedSet,
    bool isAllowedPhase,
    bool showVerdict,
  ) {
    final pos = Position(r, col);
    final letter = widget.spec.grid[r][col];
    final isRestricted =
        widget.spec.restrictedLetter != null &&
        letter == widget.spec.restrictedLetter;
    final isSelected = selectedSet.contains(pos);
    final isOuterEdge = r == 0 || col == 0 || r == 3 || col == 3;
    final isHighlighted =
        (widget.spec.visual == RuleDemoVisual.startOnEdge &&
            isOuterEdge &&
            !isSelected) ||
        (widget.spec.highlightLetter == letter && !isSelected);

    final LetterTileStatus status;
    if (isRestricted) {
      status = LetterTileStatus.restricted;
    } else if (isSelected && showVerdict) {
      status = isAllowedPhase
          ? LetterTileStatus.valid
          : LetterTileStatus.invalid;
    } else if (isSelected) {
      status = LetterTileStatus.selected;
    } else if (isHighlighted) {
      status = LetterTileStatus.special;
    } else {
      status = LetterTileStatus.normal;
    }

    return LetterTile(letter: letter, size: tileSize, status: status);
  }

  int _vowelCount(String s) {
    var count = 0;
    for (var i = 0; i < s.length; i++) {
      if (GameConfig.vowels.contains(s[i])) count++;
    }
    return count;
  }
}
