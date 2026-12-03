import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/audio_service.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../gameplay/engine/rules.dart';
import '../gameplay/models/models.dart';
import '../home/progress_notifier.dart';

/// Shows [RuleIntroModal] if the level introduces an unseen rule, then navigates
/// to the Game Screen on confirmation.
Future<void> launchLevelWithRuleIntro(
  BuildContext context,
  WidgetRef ref,
  LevelDef level, {
  bool isResuming = false,
  bool replace = false,
}) async {
  final introId = level.introRuleId;
  final seen = ref.read(progressNotifierProvider).seenRuleIntros;

  void navigate() {
    if (replace) {
      context.go(AppRoutes.gameLevel(level.id));
    } else {
      context.push(AppRoutes.gameLevel(level.id));
    }
  }

  if (isResuming || introId == null || seen.contains(introId)) {
    navigate();
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    builder: (_) => RuleIntroModal(
      level: level,
      primaryLabel: "GOT IT, LET'S PLAY",
      secondaryLabel: 'Back to Levels',
    ),
  );

  if (confirmed == true) {
    await ref
        .read(progressNotifierProvider.notifier)
        .markRuleIntroSeen(introId);
    if (context.mounted) {
      navigate();
    }
  }
}

/// Reusable Rule Intro modal matching Stitch `05_rule_intro_light/dark.html`.
class RuleIntroModal extends ConsumerWidget {
  const RuleIntroModal({
    super.key,
    required this.level,
    this.primaryLabel = "GOT IT, LET'S PLAY",
    this.secondaryLabel = 'Back to Levels',
  });

  final LevelDef level;
  final String primaryLabel;
  final String secondaryLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.twistColors;
    final rules = RuleRegistry.fromSpecs(level.rules);
    final isCombo = rules.length > 1;

    return ModalContainer(
      onDismiss: () => Navigator.of(context).pop(false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.fullAll,
            ),
            child: Text(
              'LEVEL ${level.id.toString().padLeft(2, '0')}',
              style: AppTextStyles.labelSm.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isCombo ? 'Rule Combo!' : 'A New Twist!',
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineMd.copyWith(color: c.onCard),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Every rule changes your strategy.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(color: c.muted),
          ),
          const SizedBox(height: AppSpacing.md),

          // Mini-grid rule illustration
          _RuleMiniGrid(rules: rules),
          const SizedBox(height: AppSpacing.md),

          // Rule card(s)
          for (var i = 0; i < rules.length; i++) ...[
            _RuleExplanationCard(
              rule: rules[i],
              badgeLabel: isCombo ? 'RULE ${i + 1}' : 'YOUR NEW RULE',
            ),
            if (i < rules.length - 1) const SizedBox(height: AppSpacing.sm),
          ],

          if (rules.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _ExamplesRow(rule: rules.first),
          ],

          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: primaryLabel,
            onPressed: () {
              ref.read(audioServiceProvider).playSfx(SoundEffect.button);
              Navigator.of(context).pop(true);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: secondaryLabel,
            onPressed: () {
              ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
              Navigator.of(context).pop(false);
            },
          ),
        ],
      ),
    );
  }
}

class _RuleMiniGrid extends StatelessWidget {
  const _RuleMiniGrid({required this.rules});

  final List<LevelRule> rules;

  static const _letters = [
    ['S', 'T', 'A', 'R'],
    ['P', 'E', 'O', 'N'],
    ['C', 'L', 'I', 'D'],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final restricted = <String>{
      for (final r in rules)
        if (r is NoLetterRule) r.letter,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < _letters.length; r++)
            Padding(
              padding: EdgeInsets.only(bottom: r < _letters.length - 1 ? 4 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < _letters[r].length; col++)
                    Padding(
                      padding: EdgeInsets.only(
                        right: col < _letters[r].length - 1 ? 4 : 0,
                      ),
                      child: LetterTile(
                        letter: _letters[r][col],
                        size: 36,
                        status: restricted.contains(_letters[r][col])
                            ? LetterTileStatus.restricted
                            : (r == 0 && !restricted.contains('A')
                                  ? LetterTileStatus.selected
                                  : LetterTileStatus.normal),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RuleExplanationCard extends StatelessWidget {
  const _RuleExplanationCard({required this.rule, required this.badgeLabel});

  final LevelRule rule;
  final String badgeLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: c.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            badgeLabel,
            style: AppTextStyles.labelSm.copyWith(
              color: c.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rule.title,
            style: AppTextStyles.headlineSm.copyWith(
              color: c.primary,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            rule.description,
            style: AppTextStyles.bodyMd.copyWith(color: c.onSurface),
          ),
        ],
      ),
    );
  }
}

class _ExamplesRow extends StatelessWidget {
  const _ExamplesRow({required this.rule});

  final LevelRule rule;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: c.completed,
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: c.success, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rule.validExample,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontFamily: AppTextStyles.displayFamily,
                          fontWeight: FontWeight.w700,
                          color: c.onCompleted,
                        ),
                      ),
                      Text(
                        'Allowed',
                        style: AppTextStyles.labelSm.copyWith(
                          color: c.success,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: c.error.withValues(alpha: 0.14),
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              children: [
                Icon(Icons.cancel_rounded, color: c.error, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rule.invalidExample,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontFamily: AppTextStyles.displayFamily,
                          fontWeight: FontWeight.w700,
                          color: c.onCard,
                        ),
                      ),
                      Text(
                        'Not Allowed',
                        style: AppTextStyles.labelSm.copyWith(
                          color: c.error,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
