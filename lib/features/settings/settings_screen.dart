import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/ads/consent_service.dart';
import '../../core/audio/audio_service.dart';
import '../../core/storage/storage_models.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';
import '../home/progress_notifier.dart';
import 'legal_document_modal.dart';
import 'settings_notifier.dart';

/// Settings screen matching Stitch `10_settings_light/dark.html`.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.standalone = false});

  final bool standalone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.twistColors;
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final consent =
        ref.watch(consentSnapshotProvider).valueOrNull ??
        ref.read(consentServiceProvider).current;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Settings',
              subtitle: 'Make the game yours.',
              onBack: () {
                if (standalone) {
                  Navigator.of(context).pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: [
                  const _SectionLabel('SOUND & FEEDBACK'),
                  GameCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        ToggleTile(
                          icon: Icons.volume_up_rounded,
                          title: 'Sound Effects',
                          subtitle: 'Game sounds and interactions.',
                          value: settings.sfx,
                          onChanged: (v) => notifier.setSfx(v),
                        ),
                        const Divider(height: 1),
                        ToggleTile(
                          icon: Icons.music_note_rounded,
                          title: 'Background Music',
                          subtitle: 'Music during gameplay.',
                          value: settings.music,
                          onChanged: (v) => notifier.setMusic(v),
                        ),
                        const Divider(height: 1),
                        ToggleTile(
                          icon: Icons.vibration_rounded,
                          title: 'Vibration',
                          subtitle: 'Feedback when selecting tiles.',
                          value: settings.vibration,
                          onChanged: (v) => notifier.setVibration(v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const _SectionLabel('APPEARANCE'),
                  GameCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: AppRadius.mdAll,
                              ),
                              child: Icon(
                                Icons.palette_rounded,
                                size: 20,
                                color: c.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Theme',
                                    style: AppTextStyles.bodyMd.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: c.onCard,
                                    ),
                                  ),
                                  Text(
                                    'Choose Light, Dark, or System.',
                                    style: AppTextStyles.labelSm.copyWith(
                                      color: c.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            _ThemeChip(
                              icon: Icons.light_mode_rounded,
                              label: 'Light',
                              selected: settings.themeMode == ThemeMode.light,
                              onTap: () =>
                                  notifier.setThemeMode(ThemeMode.light),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _ThemeChip(
                              icon: Icons.dark_mode_rounded,
                              label: 'Dark',
                              selected: settings.themeMode == ThemeMode.dark,
                              onTap: () =>
                                  notifier.setThemeMode(ThemeMode.dark),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            _ThemeChip(
                              icon: Icons.contrast_rounded,
                              label: 'System',
                              selected: settings.themeMode == ThemeMode.system,
                              onTap: () =>
                                  notifier.setThemeMode(ThemeMode.system),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const _SectionLabel('GAMEPLAY'),
                  GameCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        ToggleTile(
                          icon: Icons.menu_book_rounded,
                          title: 'Show Word Definitions',
                          subtitle: 'Display meanings of discovered words.',
                          value: settings.showDefinitions,
                          onChanged: (v) => notifier.setShowDefinitions(v),
                        ),
                        const Divider(height: 1),
                        ToggleTile(
                          icon: Icons.restart_alt_rounded,
                          title: 'Confirm Before Restarting',
                          subtitle: 'Prevent accidental level restarts.',
                          value: settings.confirmRestart,
                          onChanged: (v) => notifier.setConfirmRestart(v),
                        ),
                        const Divider(height: 1),
                        ToggleTile(
                          icon: Icons.record_voice_over_rounded,
                          title: 'Read Words Aloud',
                          subtitle: 'Speak valid words when submitted.',
                          value: settings.readWordsAloud,
                          onChanged: (v) => notifier.setReadWordsAloud(v),
                        ),
                        const Divider(height: 1),
                        ToggleTile(
                          icon: Icons.speaker_notes_rounded,
                          title: 'Read Meaning Too',
                          subtitle: 'Include definition when speaking.',
                          value: settings.readMeaning,
                          onChanged: (v) => notifier.setReadMeaning(v),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Speech Rate',
                                style: AppTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: c.onCard,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  _ThemeChip(
                                    icon: Icons.speed_rounded,
                                    label: 'Slow',
                                    selected:
                                        settings.speechRate ==
                                        SpeechRatePreset.slow,
                                    onTap: () => notifier.setSpeechRate(
                                      SpeechRatePreset.slow,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _ThemeChip(
                                    icon: Icons.speed_rounded,
                                    label: 'Normal',
                                    selected:
                                        settings.speechRate ==
                                        SpeechRatePreset.normal,
                                    onTap: () => notifier.setSpeechRate(
                                      SpeechRatePreset.normal,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _ThemeChip(
                                    icon: Icons.speed_rounded,
                                    label: 'Fast',
                                    selected:
                                        settings.speechRate ==
                                        SpeechRatePreset.fast,
                                    onTap: () => notifier.setSpeechRate(
                                      SpeechRatePreset.fast,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const _SectionLabel('DATA & PROGRESS'),
                  GameCard(
                    onTap: () => _confirmReset(context, ref),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c.error.withValues(alpha: 0.14),
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: c.error,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Reset Game Progress',
                                style: AppTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: c.error,
                                ),
                              ),
                              Text(
                                'Completed levels and earned stars will be lost.',
                                style: AppTextStyles.labelSm.copyWith(
                                  color: c.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.muted),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  const _SectionLabel('ABOUT'),
                  GameCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: AppTextStyles.headlineSm.copyWith(
                                  color: c.accent,
                                ),
                                children: [
                                  const TextSpan(text: 'Twist'),
                                  TextSpan(
                                    text: 'W',
                                    style: TextStyle(color: c.primary),
                                  ),
                                  const TextSpan(text: 'ord'),
                                ],
                              ),
                            ),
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
                                'Version 1.0.0',
                                style: AppTextStyles.labelSm.copyWith(
                                  color: c.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'A word game where the rules change every level.',
                          style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (consent.isPrivacyOptionsRequired) ...[
                          const Divider(height: 1),
                          _AboutLinkRow(
                            title: 'Ad privacy choices',
                            onTap: () => ref
                                .read(consentServiceProvider)
                                .showPrivacyOptionsForm(),
                          ),
                        ],
                        const Divider(height: 1),
                        _AboutLinkRow(
                          title: 'Privacy Policy',
                          onTap: () => showDialog<void>(
                            context: context,
                            barrierColor: Colors.transparent,
                            builder: (_) => const LegalDocumentModal(
                              title: 'Privacy Policy',
                              assetPath: 'assets/legal/privacy_policy.md',
                              urlConfigKey: 'privacyPolicyUrl',
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _AboutLinkRow(
                          title: 'Terms of Service',
                          onTap: () => showDialog<void>(
                            context: context,
                            barrierColor: Colors.transparent,
                            builder: (_) => const LegalDocumentModal(
                              title: 'Terms of Service',
                              assetPath: 'assets/legal/terms.md',
                              urlConfigKey: 'termsUrl',
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        _AboutLinkRow(
                          title: 'Credits',
                          onTap: () => _showInfoModal(
                            context,
                            title: 'Credits',
                            body:
                                'Word List: Public-domain ENABLE dictionary (filtered 3–8 letters).\n'
                                'Definitions: Princeton University "About WordNet." WordNet 3.0 (BSD-style open license).\n'
                                'Typography: Fredoka & Varela Round (SIL Open Font License).\n'
                                'Audio: Synthesized offline sound effects.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final c = context.twistColors;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => ModalContainer(
        onDismiss: () => Navigator.of(ctx).pop(false),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_rounded, size: 40, color: c.error),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Reset Game Progress?',
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineSm.copyWith(color: c.onCard),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'All completed levels and earned stars will be permanently lost.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMd.copyWith(color: c.muted),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Cancel',
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Reset',
              isDestructive: true,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      ref.read(audioServiceProvider).playSfx(SoundEffect.clear);
      await ref.read(progressNotifierProvider.notifier).resetProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game progress has been reset.')),
        );
      }
    }
  }

  Future<void> _showInfoModal(
    BuildContext context, {
    required String title,
    required String body,
  }) async {
    final c = context.twistColors;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.transparent,
      builder: (ctx) => ModalContainer(
        onDismiss: () => Navigator.of(ctx).pop(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.headlineSm.copyWith(color: c.onCard),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(body, style: AppTextStyles.bodyMd.copyWith(color: c.muted)),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Close',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.xs),
      child: Text(
        text,
        style: AppTextStyles.labelSm.copyWith(
          color: c.muted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.primary : c.surface,
            borderRadius: AppRadius.mdAll,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: selected ? c.onPrimary : c.onSurface),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSm.copyWith(
                    color: selected ? c.onPrimary : c.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutLinkRow extends StatelessWidget {
  const _AboutLinkRow({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: AppTextStyles.bodyMd.copyWith(color: c.onCard)),
            Icon(Icons.chevron_right_rounded, color: c.muted, size: 20),
          ],
        ),
      ),
    );
  }
}
