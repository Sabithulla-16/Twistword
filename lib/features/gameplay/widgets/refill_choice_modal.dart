import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ads/hint_ad_controller.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/colors.dart';
import '../../../shared/widgets/widgets.dart';
import '../../home/progress_notifier.dart';
import '../controller/game_controller.dart';
import '../models/game_config.dart';

enum RefillPowerUpKind { hint, shuffle }

/// In-game modal offering both Coin purchase (and Store bag usage) and
/// Rewarded Ad refill when the player runs out of Hints or Shuffles.
class RefillChoiceModal extends ConsumerWidget {
  const RefillChoiceModal({super.key, required this.kind});

  final RefillPowerUpKind kind;

  static Future<void> show(BuildContext context, RefillPowerUpKind kind) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (_) => RefillChoiceModal(kind: kind),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.twistColors;
    final progress = ref.watch(progressNotifierProvider);
    final hintAd = ref.watch(hintAdControllerProvider);

    final isHint = kind == RefillPowerUpKind.hint;
    final title = isHint ? 'Out of Hints' : 'Out of Shuffles';
    final packSize = isHint
        ? GameConfig.hintPackSize
        : GameConfig.shufflePackSize;
    final packPrice = isHint
        ? GameConfig.hintPackPrice
        : GameConfig.shufflePackPrice;
    final adPackSize = isHint
        ? GameConfig.hintsPerRewardedAd
        : GameConfig.shufflesPerRewardedAd;
    final storedCount = isHint ? progress.storedHints : progress.storedShuffles;
    final canAfford = progress.coins >= packPrice;

    final adKind = isHint
        ? RewardedRefillKind.hint
        : RewardedRefillKind.shuffle;
    final adRefillsLeft = hintAd.refillsRemainingFor(adKind);
    final adSubtitle = switch (hintAd.visualState) {
      HintButtonVisualState.offline => 'Offline · Tap to check connection',
      HintButtonVisualState.adLoading => 'Loading ad...',
      HintButtonVisualState.adsDisabled => 'Unavailable right now',
      _ =>
        adRefillsLeft <= 0
            ? 'Ad refill limit reached'
            : 'Free · Watch a short video ($adRefillsLeft left)',
    };

    return ModalContainer(
      onDismiss: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                isHint ? AppIcons.hint : AppIcons.shuffle,
                color: c.primary,
                size: 28,
              ),
              StatChip(
                icon: AppIcons.coin,
                value: '${progress.coins}',
                iconColor: c.secondary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.headlineSm.copyWith(color: c.onCard),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isHint
                ? 'Choose how you want to refill your hints:'
                : 'Choose how you want to refill your shuffles:',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd.copyWith(color: c.muted),
          ),
          const SizedBox(height: AppSpacing.md),

          if (storedCount > 0) ...[
            PrimaryButton(
              label: 'Use 1 from Store Bag ($storedCount left)',
              icon: Icons.inventory_2_rounded,
              onPressed: () async {
                final ctrl = ref.read(gameControllerProvider.notifier);
                final ok = isHint
                    ? await ctrl.useStoredHint()
                    : await ctrl.useStoredShuffle();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  if (ok) {
                    ref.read(audioServiceProvider).playSfx(SoundEffect.valid);
                  }
                }
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          PrimaryButton(
            label: 'Watch Ad (+$adPackSize ${isHint ? 'Hints' : 'Shuffles'})',
            icon: Icons.smart_display_rounded,
            onPressed: () async {
              Navigator.of(context).pop();
              final gameCtrl = ref.read(gameControllerProvider.notifier);
              await ref
                  .read(hintAdControllerProvider.notifier)
                  .handleAdRefillTap(
                    kind: adKind,
                    onGrantAdRefill: isHint
                        ? gameCtrl.grantAdHintRefill
                        : gameCtrl.grantAdShuffleRefill,
                  );
            },
          ),
          const SizedBox(height: 4),
          Text(
            adSubtitle,
            style: AppTextStyles.labelSm.copyWith(color: c.muted),
          ),
          const SizedBox(height: AppSpacing.sm),

          SecondaryButton(
            label: canAfford
                ? 'Buy +$packSize ($packPrice Coins)'
                : 'Buy +$packSize (Need $packPrice Coins)',
            icon: AppIcons.coin,
            onPressed: canAfford
                ? () async {
                    final gameCtrl = ref.read(gameControllerProvider.notifier);
                    final ok = isHint
                        ? await gameCtrl.buyInGameHints()
                        : await gameCtrl.buyInGameShuffles();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      if (ok) {
                        ref
                            .read(audioServiceProvider)
                            .playSfx(SoundEffect.valid);
                      }
                    }
                  }
                : null,
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: AppTextStyles.labelSm.copyWith(color: c.muted),
            ),
          ),
        ],
      ),
    );
  }
}
