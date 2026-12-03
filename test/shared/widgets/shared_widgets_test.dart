import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/theme/app_spacing.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/shared/widgets/widgets.dart';

Widget _wrap(Widget child, ThemeMode mode) {
  return MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: mode,
    home: Scaffold(body: SafeArea(child: child)),
  );
}

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Shared widgets render without overflow in $mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var tapped = false;
      var navIndex = 0;
      var toggleVal = true;

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                AppHeader(
                  title: 'Test Header',
                  subtitle: 'Subtitle',
                  onBack: () {},
                  trailing: const [
                    StatChip(icon: Icons.star_rounded, value: '12'),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: LetterTileStatus.values
                      .map(
                        (s) => LetterTile(
                          letter: 'A',
                          status: s,
                          points: 1,
                          onTap: () => tapped = true,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(label: 'Play', onPressed: () => tapped = true),
                const SizedBox(height: AppSpacing.sm),
                SecondaryButton(label: 'Back', onPressed: () {}),
                const SizedBox(height: AppSpacing.sm),
                const GameCard(child: Text('Card content')),
                const SizedBox(height: AppSpacing.sm),
                const StarRow(stars: 2),
                const SizedBox(height: AppSpacing.sm),
                const GameProgressBar(value: 0.6),
                const SizedBox(height: AppSpacing.sm),
                ToggleTile(
                  icon: Icons.volume_up_rounded,
                  title: 'Sound Effects',
                  value: toggleVal,
                  onChanged: (v) => toggleVal = v,
                ),
                AppBottomNav(
                  currentIndex: navIndex,
                  onTap: (i) => navIndex = i,
                ),
              ],
            ),
          ),
          mode,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Play'));
      expect(tapped, isTrue);
      await tester.tap(find.text('Levels'));
      expect(navIndex, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ModalContainer renders and animates in $mode', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ModalContainer(onDismiss: () {}, child: const Text('Inside Modal')),
          mode,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Inside Modal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
