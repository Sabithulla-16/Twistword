import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/audio/audio_service.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/game_card.dart';
import '../../shared/widgets/letter_tile.dart';
import '../../shared/widgets/primary_button.dart';

/// 3-page swipeable onboarding flow matching Stitch `02a`–`02c`.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    ref.read(audioServiceProvider).playSfx(SoundEffect.button);
    await ref.read(settingsRepositoryProvider).setOnboardingDone(true);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  void _nextPage() {
    ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: AppMotion.normal,
        curve: AppMotion.easeOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: [
              // Top bar: TwistWord logo + Skip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: c.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'TwistWord',
                        style: AppTextStyles.headlineSm.copyWith(
                          color: c.accent,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _completeOnboarding,
                    child: Text(
                      'Skip',
                      style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                    ),
                  ),
                ],
              ),

              // Swipeable pages
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (i) => setState(() => _currentPage = i),
                  children: const [
                    _OnboardingPage(
                      illustration: _Page1Illustration(),
                      title: 'Build Your Words',
                      description:
                          'Connect letters, discover words, and turn every move into points.',
                    ),
                    _OnboardingPage(
                      illustration: _Page2Illustration(),
                      title: 'Rules Change Everything',
                      description:
                          'Every level brings a new challenge. Think carefully and adapt your strategy.',
                    ),
                    _OnboardingPage(
                      illustration: _Page3Illustration(),
                      title: 'Every Move Changes the Board',
                      description:
                          'Used letters disappear, new spaces open up, and the remaining tiles fall into place.',
                    ),
                  ],
                ),
              ),

              // Pagination dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: AppMotion.quick,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? c.primary : c.starUnearned,
                      borderRadius: AppRadius.fullAll,
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Primary CTA
              PrimaryButton(
                label: _currentPage == 2 ? "Let's Play" : 'Next',
                onPressed: _nextPage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.illustration,
    required this.title,
    required this.description,
  });

  final Widget illustration;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: illustration),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.headlineMd.copyWith(color: c.onBackground),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          description,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMd.copyWith(color: c.muted),
        ),
      ],
    );
  }
}

class _Page1Illustration extends StatelessWidget {
  const _Page1Illustration();

  static const _grid = [
    ['S', 'T', 'M', 'L'],
    ['P', 'A', 'R', 'N'],
    ['C', 'O', 'D', 'E'],
    ['B', 'W', 'I', 'K'],
  ];

  // S(0,0), T(0,1), A(1,1), R(1,2)
  static const _selected = {(0, 0), (0, 1), (1, 1), (1, 2)};

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return GameCard(
      backgroundColor: c.surface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < 4; r++)
            Padding(
              padding: EdgeInsets.only(bottom: r < 3 ? 6 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < 4; col++)
                    Padding(
                      padding: EdgeInsets.only(right: col < 3 ? 6 : 0),
                      child: LetterTile(
                        letter: _grid[r][col],
                        size: 46,
                        status: _selected.contains((r, col))
                            ? LetterTileStatus.selected
                            : LetterTileStatus.normal,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 2,
            ),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: AppRadius.fullAll,
              border: Border.all(color: c.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'STAR',
                  style: AppTextStyles.headlineSm.copyWith(
                    color: c.onCard,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '+40 pts',
                  style: AppTextStyles.bodyMd.copyWith(
                    color: c.success,
                    fontWeight: FontWeight.w700,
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

class _Page2Illustration extends StatelessWidget {
  const _Page2Illustration();

  static const _rows = [
    ['P', 'L', 'R', 'T'],
    ['M', 'A', 'E', 'N'],
    ['S', 'Y', 'O', 'D'],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return GameCard(
      backgroundColor: c.surface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: AppRadius.lgAll,
              border: Border.all(color: c.primary.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shuffle_rounded, size: 18, color: c.primary),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level Rule',
                      style: AppTextStyles.labelSm.copyWith(color: c.muted),
                    ),
                    Text(
                      'NO LETTER E',
                      style: AppTextStyles.bodyMd.copyWith(
                        fontFamily: AppTextStyles.displayFamily,
                        fontWeight: FontWeight.w700,
                        color: c.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var r = 0; r < _rows.length; r++)
            Padding(
              padding: EdgeInsets.only(bottom: r < _rows.length - 1 ? 6 : 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < 4; col++)
                    Padding(
                      padding: EdgeInsets.only(right: col < 3 ? 6 : 0),
                      child: LetterTile(
                        letter: _rows[r][col],
                        size: 46,
                        status: _rows[r][col] == 'E'
                            ? LetterTileStatus.restricted
                            : LetterTileStatus.normal,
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

class _Page3Illustration extends StatelessWidget {
  const _Page3Illustration();

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;

    return GameCard(
      backgroundColor: c.surface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Before column
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '1. Word Cleared',
                    style: AppTextStyles.labelSm.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _miniRow(['M', 'R', 'S'], LetterTileStatus.normal),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      3,
                      (_) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.arrow_downward_rounded,
                          size: 16,
                          color: c.secondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _miniRow(['C', 'A', 'T'], LetterTileStatus.valid),
                  const SizedBox(height: 4),
                  _miniRow(['D', 'O', 'N'], LetterTileStatus.normal),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: c.accent,
                  size: 22,
                ),
              ),
              // After column
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '2. Tiles Fall',
                    style: AppTextStyles.labelSm.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _miniRow(['?', '?', '?'], LetterTileStatus.special),
                  const SizedBox(height: 24),
                  _miniRow(['M', 'R', 'S'], LetterTileStatus.normal),
                  const SizedBox(height: 4),
                  _miniRow(['D', 'O', 'N'], LetterTileStatus.normal),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.south_rounded, size: 16, color: c.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Gravity shifts every column',
                style: AppTextStyles.labelSm.copyWith(
                  color: c.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniRow(List<String> letters, LetterTileStatus status) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < letters.length; i++)
          Padding(
            padding: EdgeInsets.only(right: i < letters.length - 1 ? 4 : 0),
            child: LetterTile(letter: letters[i], size: 36, status: status),
          ),
      ],
    );
  }
}
