import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/audio_service.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../gameplay/controller/game_assets.dart';
import '../gameplay/engine/dictionary.dart';
import '../gameplay/engine/rules.dart';
import '../gameplay/models/models.dart';
import '../home/progress_notifier.dart';
import 'rule_demo.dart';

/// Shows [RuleIntroModal] if the level introduces any unseen rule (keyed by
/// `rule.introKey`), then navigates to the Game Screen on confirmation.
Future<void> launchLevelWithRuleIntro(
  BuildContext context,
  WidgetRef ref,
  LevelDef level, {
  bool isResuming = false,
  bool replace = false,
}) async {
  final rules = RuleRegistry.fromSpecs(level.rules);
  final seen = ref.read(progressNotifierProvider).seenRuleIntros;
  final hasUnseenRule = rules.any((r) => !seen.contains(r.introKey));

  void navigate() {
    if (replace) {
      context.go(AppRoutes.gameLevel(level.id));
    } else {
      context.push(AppRoutes.gameLevel(level.id));
    }
  }

  if (isResuming || rules.isEmpty || !hasUnseenRule) {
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
    final notifier = ref.read(progressNotifierProvider.notifier);
    for (final r in rules) {
      await notifier.markRuleIntroSeen(r.introKey);
    }
    if (level.introRuleId != null) {
      await notifier.markRuleIntroSeen(level.introRuleId!);
    }
    if (context.mounted) {
      navigate();
    }
  }
}

/// Reusable animated Rule Intro stepper modal matching Stitch `05_rule_intro`.
class RuleIntroModal extends ConsumerStatefulWidget {
  const RuleIntroModal({
    super.key,
    required this.level,
    this.isDaily = false,
    this.primaryLabel = "GOT IT, LET'S PLAY",
    this.secondaryLabel = 'Back to Levels',
    this.replayAll = false,
  });

  final LevelDef level;
  final bool isDaily;
  final String primaryLabel;
  final String secondaryLabel;
  final bool replayAll;

  @override
  ConsumerState<RuleIntroModal> createState() => _RuleIntroModalState();
}

class _RuleIntroModalState extends ConsumerState<RuleIntroModal> {
  final PageController _pageController = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final allRules = RuleRegistry.fromSpecs(widget.level.rules);
    final seen = ref.watch(progressNotifierProvider).seenRuleIntros;
    final dict = ref.watch(gameAssetsProvider)?.dictionary;

    final rulesToExplain = widget.replayAll
        ? allRules
        : allRules.where((r) => !seen.contains(r.introKey)).toList();

    final pages = <_StepperPageData>[
      for (var i = 0; i < rulesToExplain.length; i++)
        _StepperPageData.single(
          rule: rulesToExplain[i],
          badge: allRules.length > 1 ? 'RULE ${i + 1}' : 'YOUR NEW RULE',
        ),
      if (allRules.length > 1 || rulesToExplain.isEmpty)
        _StepperPageData.combined(rules: allRules),
    ];

    final pageCount = pages.length;
    final currentIdx = _pageIndex.clamp(0, pageCount - 1);
    final isLast = currentIdx == pageCount - 1;

    return ModalContainer(
      onDismiss: () => Navigator.of(context).pop(false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row: Level pill + Skip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  widget.isDaily
                      ? "TODAY'S TWIST"
                      : 'LEVEL ${widget.level.id.toString().padLeft(2, '0')}',
                  style: AppTextStyles.labelSm.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!isLast)
                TextButton(
                  onPressed: () {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                    _pageController.animateToPage(
                      pageCount - 1,
                      duration: AppMotion.normal,
                      curve: AppMotion.easeOut,
                    );
                  },
                  child: Text(
                    'Skip',
                    style: AppTextStyles.labelSm.copyWith(
                      color: c.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),

          // Stepper pages
          SizedBox(
            height: 360,
            child: PageView.builder(
              controller: _pageController,
              itemCount: pageCount,
              onPageChanged: (i) => setState(() => _pageIndex = i),
              itemBuilder: (context, idx) {
                final page = pages[idx];
                return SingleChildScrollView(
                  child: page.isCombined
                      ? _CombinedRulePage(rules: page.rules, dict: dict)
                      : _SingleRulePage(
                          rule: page.rule!,
                          badgeLabel: page.badge!,
                          dict: dict,
                        ),
                );
              },
            ),
          ),

          if (pageCount > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(pageCount, (i) {
                final active = i == currentIdx;
                return AnimatedContainer(
                  duration: AppMotion.quick,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? c.primary : c.starUnearned,
                    borderRadius: AppRadius.fullAll,
                  ),
                );
              }),
            ),
          ],

          const SizedBox(height: AppSpacing.md),

          if (pageCount > 1 && !isLast)
            Row(
              children: [
                if (currentIdx > 0) ...[
                  Expanded(
                    child: SecondaryButton(
                      label: 'Back',
                      onPressed: () {
                        ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                        _pageController.previousPage(
                          duration: AppMotion.normal,
                          curve: AppMotion.easeOut,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: PrimaryButton(
                    label: 'Next',
                    onPressed: () {
                      ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                      _pageController.nextPage(
                        duration: AppMotion.normal,
                        curve: AppMotion.easeOut,
                      );
                    },
                  ),
                ),
              ],
            )
          else ...[
            PrimaryButton(
              label: widget.primaryLabel,
              onPressed: () {
                ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                Navigator.of(context).pop(true);
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            if (pageCount > 1 && currentIdx > 0)
              SecondaryButton(
                label: 'Back',
                onPressed: () {
                  ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                  _pageController.previousPage(
                    duration: AppMotion.normal,
                    curve: AppMotion.easeOut,
                  );
                },
              )
            else
              SecondaryButton(
                label: widget.secondaryLabel,
                onPressed: () {
                  ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                  Navigator.of(context).pop(false);
                },
              ),
          ],
        ],
      ),
    );
  }
}

class _StepperPageData {
  const _StepperPageData._({
    this.rule,
    this.badge,
    this.rules = const [],
    required this.isCombined,
  });

  factory _StepperPageData.single({
    required LevelRule rule,
    required String badge,
  }) => _StepperPageData._(rule: rule, badge: badge, isCombined: false);

  factory _StepperPageData.combined({required List<LevelRule> rules}) =>
      _StepperPageData._(rules: rules, isCombined: true);

  final LevelRule? rule;
  final String? badge;
  final List<LevelRule> rules;
  final bool isCombined;
}

class _SingleRulePage extends StatelessWidget {
  const _SingleRulePage({
    required this.rule,
    required this.badgeLabel,
    required this.dict,
  });

  final LevelRule rule;
  final String badgeLabel;
  final Dictionary? dict;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final spec = RuleDemoSpec.forRule(rule, dict);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'A New Twist!',
          textAlign: TextAlign.center,
          style: AppTextStyles.headlineMd.copyWith(color: c.onCard),
        ),
        const SizedBox(height: AppSpacing.xs),
        RuleDemo(spec: spec),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm + 4),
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
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                rule.description,
                style: AppTextStyles.bodyMd.copyWith(
                  color: c.onSurface,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CombinedRulePage extends StatelessWidget {
  const _CombinedRulePage({required this.rules, required this.dict});

  final List<LevelRule> rules;
  final Dictionary? dict;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final spec = RuleDemoSpec.forRuleSet(rules, dict);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'All Rules in This Level',
          textAlign: TextAlign.center,
          style: AppTextStyles.headlineMd.copyWith(
            color: c.onCard,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final r in rules)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadius.fullAll,
                  border: Border.all(color: c.primary.withValues(alpha: 0.35)),
                ),
                child: Text(
                  r.title,
                  style: AppTextStyles.labelSm.copyWith(
                    color: c.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        RuleDemo(spec: spec),
      ],
    );
  }
}
