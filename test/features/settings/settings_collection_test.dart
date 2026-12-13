import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/audio/audio_service.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/collection/collection_screen.dart';
import 'package:twistword/features/home/progress_notifier.dart';
import 'package:twistword/features/settings/settings_notifier.dart';
import 'package:twistword/features/settings/settings_screen.dart';

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('SettingsScreen & CollectionScreen render in $mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            audioServiceProvider.overrideWithValue(
              AudioService(
                isSfxEnabled: () => false,
                isMusicEnabled: () => false,
                enabled: false,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Make the game yours.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch theme to dark via UI
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      );
      expect(
        container.read(settingsNotifierProvider).themeMode,
        ThemeMode.dark,
      );
    });
  }

  testWidgets('CollectionScreen displays real word count', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    SharedPreferences.setMockInitialValues({
      'twistword_data_v1':
          '{"version":1,"progress":{"wordCollection":["star","stone","twist"]}}',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CollectionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('53929'), findsNothing);
    expect(find.text('STAR'), findsOneWidget);
    expect(find.text('STONE'), findsOneWidget);
    expect(find.text('TWIST'), findsOneWidget);
    expect(find.text('Coming Soon'), findsNothing);
    expect(tester.takeException(), isNull);

    // Filter by length 5 -> only STONE remains
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(find.text('STONE'), findsOneWidget);
    expect(find.text('STAR'), findsNothing);

    // Reset progress clears collection
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CollectionScreen)),
    );
    await container.read(progressNotifierProvider.notifier).resetProgress();
    await tester.pumpAndSettle();
    expect(find.text('STAR'), findsNothing);
    expect(find.text('STONE'), findsNothing);
  });
}
