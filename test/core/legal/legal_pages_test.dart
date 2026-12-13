import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/settings/legal_document_modal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Legal generator and static site', () {
    test(
      'assets/legal/ and legal-site/ outputs exist and match key content',
      () {
        final expectedFiles = [
          'legal/legal_config.json',
          'legal/privacy_policy.md',
          'legal/terms_of_service.md',
          'assets/legal/legal_config.json',
          'assets/legal/privacy_policy.md',
          'assets/legal/terms.md',
          'legal-site/index.html',
          'legal-site/twistword/privacy-policy/index.html',
          'legal-site/twistword/terms/index.html',
          'legal-site/app-ads.txt',
          'legal-site/.nojekyll',
          'legal-site/404.html',
          'legal-site/README.md',
        ];
        for (final path in expectedFiles) {
          expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
        }

        final privacyMd = File(
          'assets/legal/privacy_policy.md',
        ).readAsStringSync();
        final privacyHtml = File(
          'legal-site/twistword/privacy-policy/index.html',
        ).readAsStringSync();
        final termsMd = File('assets/legal/terms.md').readAsStringSync();
        final termsHtml = File(
          'legal-site/twistword/terms/index.html',
        ).readAsStringSync();

        // Identical core headings & statements in Markdown and HTML.
        expect(privacyMd, contains('Google AdMob'));
        expect(privacyHtml, contains('Google AdMob'));
        expect(privacyMd, contains('User Messaging Platform (UMP)'));
        expect(privacyHtml, contains('User Messaging Platform (UMP)'));
        expect(
          privacyMd,
          contains('not directed to children under the age of 13'),
        );
        expect(
          privacyHtml,
          contains('not directed to children under the age of 13'),
        );
        expect(termsMd, contains('Terms of Service for TwistWord'));
        expect(termsHtml, contains('Terms of Service for TwistWord'));

        // Basic valid HTML & no external requests / JS frameworks.
        for (final html in [
          privacyHtml,
          termsHtml,
          File('legal-site/index.html').readAsStringSync(),
          File('legal-site/404.html').readAsStringSync(),
        ]) {
          expect(html, contains('<!DOCTYPE html>'));
          expect(html, contains('<html lang="en">'));
          expect(html, contains('</html>'));
          expect(html, contains('prefers-color-scheme: dark'));
          expect(html.toLowerCase(), isNot(contains('<script')));
          expect(html.toLowerCase(), isNot(contains('https://fonts.')));
        }

        final appAds = File('legal-site/app-ads.txt').readAsStringSync().trim();
        expect(
          appAds,
          matches(
            RegExp(
              r'^google\.com,\s*pub-[A-Z0-9]+,\s*DIRECT,\s*f08c47fec0942fa0$',
            ),
          ),
        );
      },
    );

    test('--check succeeds when all legal placeholders are filled', () {
      final result = Process.runSync('dart', [
        'run',
        'tool/build_legal.dart',
        '--check',
      ], runInShell: true);
      expect(result.exitCode, 0);
      expect(
        result.stdout.toString(),
        contains('All legal placeholders are filled.'),
      );
    });

    test(
      'LegalDocumentModal.isValidOnlineUrl rejects placeholders and accepts https',
      () {
        expect(
          LegalDocumentModal.isValidOnlineUrl('{{PRIVACY_POLICY_URL}}'),
          isFalse,
        );
        expect(LegalDocumentModal.isValidOnlineUrl(''), isFalse);
        expect(LegalDocumentModal.isValidOnlineUrl(null), isFalse);
        expect(
          LegalDocumentModal.isValidOnlineUrl(
            'https://example.github.io/twistword/privacy-policy/',
          ),
          isTrue,
        );
      },
    );

    test(
      'no emojis appear in any legal/ or legal-site/ or assets/legal/ file',
      () {
        final emojiRegex = RegExp(
          r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
          unicode: true,
        );
        for (final dirPath in ['legal', 'legal-site', 'assets/legal']) {
          final dir = Directory(dirPath);
          for (final entity in dir.listSync(recursive: true)) {
            if (entity is! File) continue;
            final text = entity.readAsStringSync();
            expect(
              emojiRegex.hasMatch(text),
              isFalse,
              reason: 'Emoji found in ${entity.path}',
            );
          }
        }
        final cfg =
            jsonDecode(File('legal/legal_config.json').readAsStringSync())
                as Map<String, dynamic>;
        expect(cfg['appName'], 'TwistWord');
      },
    );
  });

  group('In-app LegalDocumentModal UI', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
        'renders Privacy Policy & Terms without overflow ($mode at 360x640)',
        (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.runAsync(() async {
            await rootBundle.loadString('assets/legal/privacy_policy.md');
            await rootBundle.loadString('assets/legal/terms.md');
            await rootBundle.loadString('assets/legal/legal_config.json');
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: const Scaffold(
                body: LegalDocumentModal(
                  key: ValueKey('privacy'),
                  title: 'Privacy Policy',
                  assetPath: 'assets/legal/privacy_policy.md',
                  urlConfigKey: 'privacyPolicyUrl',
                  onlineUrlOverride: '{{PRIVACY_POLICY_URL}}',
                ),
              ),
            ),
          );
          await tester.pump();
          for (var i = 0; i < 20; i++) {
            if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
              break;
            }
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 25)),
            );
            await tester.pump();
          }
          await tester.pumpAndSettle();
          expect(find.text('Privacy Policy'), findsOneWidget);
          // Placeholder URL hides "Open online version".
          expect(find.text('Open online version'), findsNothing);
          expect(tester.takeException(), isNull);

          // Valid online URL shows "Open online version".
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: const Scaffold(
                body: LegalDocumentModal(
                  key: ValueKey('terms'),
                  title: 'Terms of Service',
                  assetPath: 'assets/legal/terms.md',
                  urlConfigKey: 'termsUrl',
                  onlineUrlOverride:
                      'https://example.github.io/twistword/terms/',
                ),
              ),
            ),
          );
          await tester.pump();
          for (var i = 0; i < 20; i++) {
            if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
              break;
            }
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 25)),
            );
            await tester.pump();
          }
          await tester.pumpAndSettle();
          expect(find.text('Terms of Service'), findsOneWidget);
          expect(find.text('Open online version'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
