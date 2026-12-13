import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/audio/audio_service.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../gameplay/models/game_config.dart';
import '../home/progress_notifier.dart';

/// In-app Store where players spend coins on power-ups, streak freezes, and
/// unlockable color themes (supports both Light and Dark themes).
class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key, this.standalone = false});

  final bool standalone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.twistColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = ref.watch(progressNotifierProvider);
    final notifier = ref.read(progressNotifierProvider.notifier);

    Future<void> buyItem({
      required String label,
      required int cost,
      int addHints = 0,
      int addShuffles = 0,
      int addUndos = 0,
      int addStreakFreezes = 0,
    }) async {
      final ok = await notifier.buyPowerUp(
        cost: cost,
        addHints: addHints,
        addShuffles: addShuffles,
        addUndos: addUndos,
        addStreakFreezes: addStreakFreezes,
      );
      if (!context.mounted) return;
      if (ok) {
        ref.read(audioServiceProvider).playSfx(SoundEffect.valid);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Purchased $label!')));
      } else {
        ref.read(audioServiceProvider).playSfx(SoundEffect.invalid);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Not enough coins yet.')),
          );
      }
    }

    Future<void> selectOrBuyTheme(AppThemePalette palette) async {
      final unlocked = progress.unlockedThemes.contains(palette.id);
      final ok = await notifier.buyOrSelectTheme(
        themeId: palette.id,
        cost: unlocked ? 0 : GameConfig.themeUnlockPrice,
      );
      if (!context.mounted) return;
      if (ok) {
        ref.read(audioServiceProvider).playSfx(SoundEffect.valid);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                unlocked
                    ? 'Equipped ${palette.name} theme.'
                    : 'Unlocked & equipped ${palette.name}!',
              ),
            ),
          );
      } else {
        ref.read(audioServiceProvider).playSfx(SoundEffect.invalid);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Not enough coins for this theme.')),
          );
      }
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Store',
              subtitle: 'Spend coins on power-ups & themes',
              onBack: standalone ? () => context.pop() : null,
              trailing: [
                StatChip(
                  icon: AppIcons.coin,
                  value: '${progress.coins}',
                  iconColor: c.secondary,
                  semanticsLabel: '${progress.coins} coins',
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: [
                  const _StoreSectionLabel('POWER-UPS'),
                  _PowerUpTile(
                    icon: AppIcons.hint,
                    title: 'Hint Pack (+${GameConfig.hintPackSize})',
                    subtitle:
                        'Use in any level or Daily Challenge when out of hints.',
                    ownedCount: progress.storedHints,
                    price: GameConfig.hintPackPrice,
                    canAfford: progress.coins >= GameConfig.hintPackPrice,
                    onBuy: () => buyItem(
                      label: 'Hint Pack (+${GameConfig.hintPackSize})',
                      cost: GameConfig.hintPackPrice,
                      addHints: GameConfig.hintPackSize,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _PowerUpTile(
                    icon: AppIcons.shuffle,
                    title: 'Shuffle Pack (+${GameConfig.shufflePackSize})',
                    subtitle: 'Rearrange remaining unstruck tiles anytime.',
                    ownedCount: progress.storedShuffles,
                    price: GameConfig.shufflePackPrice,
                    canAfford: progress.coins >= GameConfig.shufflePackPrice,
                    onBuy: () => buyItem(
                      label: 'Shuffle Pack (+${GameConfig.shufflePackSize})',
                      cost: GameConfig.shufflePackPrice,
                      addShuffles: GameConfig.shufflePackSize,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _PowerUpTile(
                    icon: AppIcons.undo,
                    title: 'Undo Pack (+${GameConfig.undoPackSize})',
                    subtitle: 'Step back moves when planning tricky twists.',
                    ownedCount: progress.storedUndos,
                    price: GameConfig.undoPackPrice,
                    canAfford: progress.coins >= GameConfig.undoPackPrice,
                    onBuy: () => buyItem(
                      label: 'Undo Pack (+${GameConfig.undoPackSize})',
                      cost: GameConfig.undoPackPrice,
                      addUndos: GameConfig.undoPackSize,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const _StoreSectionLabel('DAILY PROTECTION'),
                  _PowerUpTile(
                    icon: Icons.shield_rounded,
                    title: 'Streak Freeze',
                    subtitle:
                        'Protects your Daily Challenge streak if you miss a day.',
                    ownedCount: progress.streakFreezes,
                    price: GameConfig.streakFreezePrice,
                    canAfford: progress.coins >= GameConfig.streakFreezePrice,
                    onBuy: () => buyItem(
                      label: 'Streak Freeze',
                      cost: GameConfig.streakFreezePrice,
                      addStreakFreezes: 1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const _StoreSectionLabel('COLOR THEMES'),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.sm,
                          crossAxisSpacing: AppSpacing.sm,
                          childAspectRatio: 1.05,
                        ),
                    itemCount: AppTheme.palettes.length,
                    itemBuilder: (context, idx) {
                      final palette = AppTheme.palettes[idx];
                      final unlocked = progress.unlockedThemes.contains(
                        palette.id,
                      );
                      final equipped = progress.selectedTheme == palette.id;
                      final canAfford =
                          progress.coins >= GameConfig.themeUnlockPrice;
                      final primary = isDark
                          ? palette.darkPrimary
                          : palette.lightPrimary;
                      final surface = isDark
                          ? palette.darkSurface
                          : palette.lightSurface;

                      return GameCard(
                        padding: const EdgeInsets.all(AppSpacing.sm + 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _Swatch(color: primary),
                                const SizedBox(width: 4),
                                _Swatch(color: palette.secondary),
                                const SizedBox(width: 4),
                                _Swatch(color: surface),
                                const Spacer(),
                                if (equipped)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: c.success,
                                  ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              palette.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyMd.copyWith(
                                fontWeight: FontWeight.w700,
                                color: c.onCard,
                              ),
                            ),
                            Text(
                              palette.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelSm.copyWith(
                                color: c.muted,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            SizedBox(
                              width: double.infinity,
                              height: 34,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: equipped
                                      ? c.completed
                                      : (unlocked || canAfford
                                            ? c.primary
                                            : c.locked),
                                  foregroundColor: equipped
                                      ? c.onCompleted
                                      : (unlocked || canAfford
                                            ? c.onPrimary
                                            : c.onLocked),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: AppRadius.mdAll,
                                  ),
                                ),
                                onPressed: equipped
                                    ? null
                                    : () => selectOrBuyTheme(palette),
                                child: Text(
                                  equipped
                                      ? 'Equipped'
                                      : (unlocked
                                            ? 'Equip'
                                            : '${GameConfig.themeUnlockPrice} Coins'),
                                  style: AppTextStyles.labelSm.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreSectionLabel extends StatelessWidget {
  const _StoreSectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs, left: 2),
      child: Text(
        text,
        style: AppTextStyles.labelSm.copyWith(
          color: context.twistColors.muted,
          letterSpacing: 1.0,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PowerUpTile extends StatelessWidget {
  const _PowerUpTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ownedCount,
    required this.price,
    required this.canAfford,
    required this.onBuy,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int ownedCount;
  final int price;
  final bool canAfford;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return GameCard(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: AppRadius.mdAll,
            ),
            child: Icon(icon, color: c.primary, size: 22),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMd.copyWith(
                          fontWeight: FontWeight.w700,
                          color: c.onCard,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: AppRadius.fullAll,
                      ),
                      child: Text(
                        'In bag: $ownedCount',
                        style: AppTextStyles.labelSm.copyWith(
                          fontSize: 10,
                          color: c.muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSm.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: canAfford ? c.primary : c.locked,
              foregroundColor: canAfford ? c.onPrimary : c.onLocked,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xs,
              ),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
            ),
            onPressed: onBuy,
            icon: Icon(AppIcons.coin, size: 15, color: c.secondary),
            label: Text(
              '$price',
              style: AppTextStyles.labelSm.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: context.twistColors.border),
      ),
    );
  }
}
