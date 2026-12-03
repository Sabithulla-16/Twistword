import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/theme/app_motion.dart';
import 'package:twistword/core/theme/app_radius.dart';
import 'package:twistword/core/theme/app_shadows.dart';
import 'package:twistword/core/theme/app_spacing.dart';
import 'package:twistword/core/theme/app_text_styles.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/core/theme/colors.dart';

class _ThemeGallery extends StatelessWidget {
  const _ThemeGallery();

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final brightness = Theme.of(context).brightness;
    final swatches = <String, Color>{
      'background': c.background,
      'surface': c.surface,
      'card': c.card,
      'tile': c.tile,
      'primary': c.primary,
      'secondary': c.secondary,
      'accent': c.accent,
      'completed': c.completed,
      'locked': c.locked,
      'success': c.success,
      'error': c.error,
      'muted': c.muted,
      'starEarned': c.starEarned,
      'starUnearned': c.starUnearned,
    };

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TwistWord', style: AppTextStyles.displayLgMobile),
              const SizedBox(height: AppSpacing.xs),
              Text('Words. Rules. Twists.', style: AppTextStyles.titleMd),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: swatches.entries.map((e) {
                  return Container(
                    width: 84,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: e.value,
                      borderRadius: AppRadius.mdAll,
                      boxShadow: AppShadows.card(brightness),
                      border: Border.all(color: c.border),
                    ),
                    child: Text(
                      e.key,
                      style: AppTextStyles.labelSm.copyWith(
                        color: c.onBackground,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  test('TwistColors copyWith and lerp work cleanly', () {
    const light = TwistColors.light;
    const dark = TwistColors.dark;
    expect(light.copyWith(primary: dark.primary).primary, dark.primary);
    expect(light.lerp(dark, 0.0).background, light.background);
    expect(light.lerp(dark, 1.0).background, dark.background);
    expect(AppMotion.tileShift.inMilliseconds, 450);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    for (final size in const [Size(360, 640), Size(390, 844), Size(412, 915)]) {
      testWidgets(
        'Theme gallery renders in $mode at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: const _ThemeGallery(),
            ),
          );

          expect(find.text('TwistWord'), findsOneWidget);
          expect(find.text('Words. Rules. Twists.'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
