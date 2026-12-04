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
import '../gameplay/controller/game_controller.dart';
import '../gameplay/models/models.dart';
import '../settings/settings_notifier.dart';

/// Pause overlay matching Stitch `07_pause_light/dark.html`.
class PauseModal extends ConsumerStatefulWidget {
  const PauseModal({super.key});

  @override
  ConsumerState<PauseModal> createState() => _PauseModalState();
}

class _PauseModalState extends ConsumerState<PauseModal> {
  bool _confirmingQuit = false;
  bool _confirmingRestart = false;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final state = ref.watch(gameControllerProvider);
    final confirmRestart = ref.watch(
      settingsNotifierProvider.select((s) => s.confirmRestart),
    );
    final level = state.level;
    if (level == null) return const SizedBox.shrink();

    final targetText = switch (level.goal) {
      ScoreGoal(:final target) => '${state.score} / $target',
      WordsGoal(:final count) => '${state.foundWords.length} / $count words',
      CombinedGoal(:final targetScore) => '${state.score} / $targetScore',
    };

    return ModalContainer(
      onDismiss: () {
        ref.read(gameControllerProvider.notifier).resume();
        Navigator.of(context).pop();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
            child: Icon(Icons.pause_rounded, size: 30, color: c.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Game Paused',
            style: AppTextStyles.headlineMd.copyWith(color: c.onCard),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Take your time. Your puzzle is waiting!',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(color: c.muted),
          ),
          const SizedBox(height: AppSpacing.md),

          // Summary card
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.lgAll,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      state.isDaily
                          ? 'Daily Challenge · ${state.dailyDateKey ?? ''}'
                          : 'Level ${level.id.toString().padLeft(2, '0')}',
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.onSurface,
                      ),
                    ),
                    StarRow(stars: state.starsPreview, size: 18),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Current score',
                      style: AppTextStyles.labelSm.copyWith(color: c.muted),
                    ),
                    Text(
                      targetText,
                      style: AppTextStyles.bodyMd.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Moves',
                      style: AppTextStyles.labelSm.copyWith(color: c.muted),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        '${state.movesUsed} used · ${state.movesLeft} left',
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w700,
                          color: c.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                if (state.star3MaxMoves > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Targets',
                        style: AppTextStyles.labelSm.copyWith(color: c.muted),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          '3-star <= ${state.star3MaxMoves} · 2-star <= ${state.star2MaxMoves}',
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelSm.copyWith(
                            fontWeight: FontWeight.w700,
                            color: c.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (_confirmingQuit) ...[
            Text(
              state.isDaily
                  ? "Discard today's Daily Challenge progress?"
                  : 'Discard current Level ${level.id.toString().padLeft(2, '0')} progress?',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMd.copyWith(
                color: c.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: 'Keep Playing',
              onPressed: () => setState(() => _confirmingQuit = false),
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: state.isDaily ? 'Quit Daily' : 'Quit Level',
              isDestructive: true,
              onPressed: () async {
                ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                final wasDaily = state.isDaily;
                await ref.read(gameControllerProvider.notifier).abandonGame();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  context.go(wasDaily ? AppRoutes.daily : AppRoutes.levels);
                }
              },
            ),
          ] else if (_confirmingRestart) ...[
            Text(
              state.isDaily
                  ? "Restart today's Daily Challenge from the beginning?"
                  : 'Restart Level ${level.id.toString().padLeft(2, '0')} from the beginning?',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMd.copyWith(
                color: c.onCard,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: state.isDaily ? 'Restart Daily' : 'Restart Level',
              onPressed: () async {
                ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                await ref.read(gameControllerProvider.notifier).restart();
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Cancel',
              onPressed: () => setState(() => _confirmingRestart = false),
            ),
          ] else ...[
            PrimaryButton(
              label: 'RESUME GAME',
              icon: Icons.play_arrow_rounded,
              onPressed: () {
                ref.read(audioServiceProvider).playSfx(SoundEffect.button);
                ref.read(gameControllerProvider.notifier).resume();
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Restart Level',
              icon: Icons.refresh_rounded,
              onPressed: () async {
                ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                if (confirmRestart) {
                  setState(() => _confirmingRestart = true);
                } else {
                  await ref.read(gameControllerProvider.notifier).restart();
                  if (context.mounted) Navigator.of(context).pop();
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Settings',
              icon: Icons.settings_rounded,
              onPressed: () {
                ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                context.push(AppRoutes.settingsStandalone);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Quit to Level Select',
              isDestructive: true,
              onPressed: () {
                ref.read(audioServiceProvider).playSfx(SoundEffect.tap);
                setState(() => _confirmingQuit = true);
              },
            ),
          ],
        ],
      ),
    );
  }
}
