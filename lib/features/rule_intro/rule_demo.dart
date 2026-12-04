import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/letter_tile.dart';
import '../gameplay/models/models.dart';

import 'rule_demo_spec.dart';
export 'rule_demo_spec.dart';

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
    if (letter.isEmpty) {
      return SizedBox(width: tileSize, height: tileSize);
    }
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
