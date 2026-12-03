import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../home/progress_notifier.dart';

/// Word Collection tab: MVP "Coming Soon" state showing real discovered word count.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.twistColors;
    final progress = ref.watch(progressNotifierProvider);
    final words = progress.wordCollection;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Word Collection',
              subtitle: 'Your discovered words',
              onBack: () => context.go(AppRoutes.home),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  GameCard(
                    backgroundColor: c.surface,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: c.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.auto_stories_rounded,
                            size: 32,
                            color: c.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.locked,
                            borderRadius: AppRadius.fullAll,
                          ),
                          child: Text(
                            'Coming Soon',
                            style: AppTextStyles.labelSm.copyWith(
                              color: c.onLocked,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '${words.length} Words Found So Far',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headlineSm.copyWith(
                            color: c.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Every valid word you submit is saved here for the upcoming Word Encyclopedia.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  if (words.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'RECENTLY DISCOVERED',
                      style: AppTextStyles.labelSm.copyWith(
                        color: c.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: words.reversed.take(24).map((w) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: AppRadius.fullAll,
                            border: Border.all(color: c.border),
                          ),
                          child: Text(
                            w.toUpperCase(),
                            style: AppTextStyles.bodyMd.copyWith(
                              fontFamily: AppTextStyles.displayFamily,
                              fontWeight: FontWeight.w600,
                              color: c.onCard,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
