import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/app/app.dart';
import 'package:twistword/app/routes.dart';
import 'package:twistword/core/storage/storage_providers.dart';
import 'package:twistword/features/settings/settings_notifier.dart';

void main() {
  testWidgets('TwistWordApp boots and respects themeMode from settings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const TwistWordApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('TwistWord'), findsOneWidget);

    final element = tester.element(find.byType(TwistWordApp));
    final container = ProviderScope.containerOf(element);
    await container
        .read(settingsNotifierProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    await tester.pump();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);

    // Navigate through ShellRoute bottom nav
    container.read(routerProvider).go(AppRoutes.home);
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Your Level'), findsOneWidget);
  });
}
