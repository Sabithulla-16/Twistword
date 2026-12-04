import 'dart:convert';
import 'dart:io';

/// Generates `assets/legal/` and the static GitHub Pages site in `legal-site/`
/// from `legal/legal_config.json`, `legal/privacy_policy.md`, and
/// `legal/terms_of_service.md`.
///
/// Usage:
///   dart run tool/build_legal.dart
///   dart run tool/build_legal.dart --check
void main(List<String> args) {
  final checkOnly = args.contains('--check');
  final root = Directory.current;

  final configFile = File('${root.path}/legal/legal_config.json');
  final privacySrc = File('${root.path}/legal/privacy_policy.md');
  final termsSrc = File('${root.path}/legal/terms_of_service.md');

  if (!configFile.existsSync() ||
      !privacySrc.existsSync() ||
      !termsSrc.existsSync()) {
    stderr.writeln('Missing legal source files under legal/.');
    exitCode = 1;
    return;
  }

  final config =
      jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;

  final replacements = <String, String>{
    '{{DEVELOPER_NAME}}': (config['developerName'] as String? ?? '').trim(),
    '{{CONTACT_EMAIL}}': (config['contactEmail'] as String? ?? '').trim(),
    '{{APP_NAME}}': (config['appName'] as String? ?? 'TwistWord').trim(),
    '{{PACKAGE_NAME}}':
        (config['packageName'] as String? ?? 'com.twistword.twistword').trim(),
    '{{WEBSITE_BASE_URL}}': (config['websiteBaseUrl'] as String? ?? '').trim(),
    '{{PRIVACY_POLICY_URL}}': (config['privacyPolicyUrl'] as String? ?? '')
        .trim(),
    '{{TERMS_URL}}': (config['termsUrl'] as String? ?? '').trim(),
    '{{EFFECTIVE_DATE}}': (config['effectiveDate'] as String? ?? '').trim(),
    '{{COUNTRY}}': (config['country'] as String? ?? '').trim(),
  };

  final privacyMd = _applyTokens(privacySrc.readAsStringSync(), replacements);
  final termsMd = _applyTokens(termsSrc.readAsStringSync(), replacements);

  if (checkOnly) {
    final found = <String>{};
    final tokenRegex = RegExp(r'\{\{[A-Z0-9_]+\}\}');
    for (final entry in config.entries) {
      final val = entry.value?.toString() ?? '';
      for (final m in tokenRegex.allMatches(val)) {
        found.add('${entry.key}: ${m.group(0)}');
      }
      if (entry.key == 'admobPublisherId' && val.contains('XXXXXXXXXXXXXXXX')) {
        found.add('admobPublisherId: $val');
      }
    }
    for (final m in tokenRegex.allMatches(privacyMd)) {
      found.add('privacy_policy.md: ${m.group(0)}');
    }
    for (final m in tokenRegex.allMatches(termsMd)) {
      found.add('terms_of_service.md: ${m.group(0)}');
    }
    if (found.isNotEmpty) {
      stderr.writeln('Unfilled legal placeholders remain:');
      for (final item in found) {
        stderr.writeln('  - $item');
      }
      exitCode = 1;
      return;
    }
    stdout.writeln('All legal placeholders are filled.');
    return;
  }

  // 1. Write in-app assets under assets/legal/.
  final assetsLegalDir = Directory('${root.path}/assets/legal')
    ..createSync(recursive: true);
  File('${assetsLegalDir.path}/privacy_policy.md').writeAsStringSync(privacyMd);
  File('${assetsLegalDir.path}/terms.md').writeAsStringSync(termsMd);
  File('${assetsLegalDir.path}/legal_config.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(config) + '\n',
  );

  // 2. Write static GitHub Pages site under legal-site/.
  final siteDir = Directory('${root.path}/legal-site')
    ..createSync(recursive: true);
  final privacyDir = Directory('${siteDir.path}/twistword/privacy-policy')
    ..createSync(recursive: true);
  final termsDir = Directory('${siteDir.path}/twistword/terms')
    ..createSync(recursive: true);

  final appName = replacements['{{APP_NAME}}']!;
  final devName = replacements['{{DEVELOPER_NAME}}']!;
  final contactEmail = replacements['{{CONTACT_EMAIL}}']!;
  final pubId =
      (config['admobPublisherId'] as String? ?? 'pub-XXXXXXXXXXXXXXXX').trim();

  File('${siteDir.path}/.nojekyll').writeAsStringSync('');
  File(
    '${siteDir.path}/app-ads.txt',
  ).writeAsStringSync('google.com, $pubId, DIRECT, f08c47fec0942fa0\n');
  File('${siteDir.path}/index.html').writeAsStringSync(
    _renderLandingHtml(appName: appName, devName: devName, email: contactEmail),
  );
  File('${privacyDir.path}/index.html').writeAsStringSync(
    _renderDocHtml(
      title: '$appName - Privacy Policy',
      appName: appName,
      bodyHtml: _markdownToHtml(privacyMd),
    ),
  );
  File('${termsDir.path}/index.html').writeAsStringSync(
    _renderDocHtml(
      title: '$appName - Terms of Service',
      appName: appName,
      bodyHtml: _markdownToHtml(termsMd),
    ),
  );
  File(
    '${siteDir.path}/404.html',
  ).writeAsStringSync(_render404Html(appName: appName));
  File('${siteDir.path}/README.md').writeAsStringSync(_siteReadme(appName));

  stdout.writeln('Generated assets/legal/ and legal-site/ successfully.');
}

String _applyTokens(String input, Map<String, String> replacements) {
  var out = input;
  for (final entry in replacements.entries) {
    out = out.replaceAll(entry.key, entry.value);
  }
  return out;
}

String _escapeHtml(String text) {
  return text
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}

String _inlineMarkdown(String line) {
  var out = _escapeHtml(line);
  // Inline code `...`
  out = out.replaceAllMapped(
    RegExp(r'`([^`]+)`'),
    (m) => '<code>${m.group(1)}</code>',
  );
  // Bold **...**
  out = out.replaceAllMapped(
    RegExp(r'\*\*([^*]+)\*\*'),
    (m) => '<strong>${m.group(1)}</strong>',
  );
  // Auto-link https://... URLs
  out = out.replaceAllMapped(
    RegExp(r'(https?://[^\s<]+)'),
    (m) =>
        '<a href="${m.group(1)}" rel="noopener noreferrer">${m.group(1)}</a>',
  );
  return out;
}

String _markdownToHtml(String md) {
  final lines = md.replaceAll('\r\n', '\n').split('\n');
  final buf = StringBuffer();
  var inList = false;

  void closeList() {
    if (inList) {
      buf.writeln('</ul>');
      inList = false;
    }
  }

  for (final raw in lines) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      closeList();
      continue;
    }
    if (line.startsWith('# ')) {
      closeList();
      buf.writeln('<h1>${_inlineMarkdown(line.substring(2).trim())}</h1>');
    } else if (line.startsWith('## ')) {
      closeList();
      buf.writeln('<h2>${_inlineMarkdown(line.substring(3).trim())}</h2>');
    } else if (line.startsWith('- ')) {
      if (!inList) {
        buf.writeln('<ul>');
        inList = true;
      }
      buf.writeln('  <li>${_inlineMarkdown(line.substring(2).trim())}</li>');
    } else {
      closeList();
      buf.writeln('<p>${_inlineMarkdown(line.trim())}</p>');
    }
  }
  closeList();
  return buf.toString();
}

const String _sharedCss = '''
:root {
  color-scheme: light dark;
  --bg: #FAF7F2;
  --surface: #FFFFFF;
  --text: #1E293B;
  --muted: #64748B;
  --primary: #FF6B4A;
  --border: #E2E8F0;
}
@media (prefers-color-scheme: dark) {
  :root {
    --bg: #0F172A;
    --surface: #1E293B;
    --text: #F8FAFC;
    --muted: #94A3B8;
    --primary: #FF7B5C;
    --border: #334155;
  }
}
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  background: var(--bg);
  color: var(--text);
  line-height: 1.65;
}
.wrap {
  max-width: 760px;
  margin: 0 auto;
  padding: 28px 20px 56px;
}
.card {
  background: var(--surface);
  border: 1px solid var(--border);
  border-radius: 18px;
  padding: 28px 24px;
}
header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 20px;
}
.brand {
  font-weight: 800;
  font-size: 1.2rem;
  color: var(--primary);
  text-decoration: none;
}
nav a {
  color: var(--muted);
  text-decoration: none;
  margin-left: 16px;
  font-weight: 600;
  font-size: 0.95rem;
}
nav a:hover { color: var(--primary); }
h1 { margin-top: 0; font-size: 1.75rem; line-height: 1.25; }
h2 { margin-top: 1.6em; font-size: 1.2rem; }
a { color: var(--primary); }
code {
  background: rgba(148, 163, 184, 0.16);
  padding: 2px 6px;
  border-radius: 6px;
  font-size: 0.9em;
}
ul { padding-left: 20px; }
li { margin-bottom: 6px; }
.btn-row {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 20px;
}
.btn {
  display: inline-block;
  padding: 12px 18px;
  border-radius: 12px;
  background: var(--primary);
  color: #FFFFFF;
  text-decoration: none;
  font-weight: 700;
}
.btn.secondary {
  background: transparent;
  color: var(--text);
  border: 1px solid var(--border);
}
footer {
  margin-top: 20px;
  color: var(--muted);
  font-size: 0.85rem;
}
''';

String _renderLandingHtml({
  required String appName,
  required String devName,
  required String email,
}) {
  return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${_escapeHtml(appName)} - Official Legal &amp; App Info</title>
  <style>$_sharedCss</style>
</head>
<body>
  <div class="wrap">
    <header>
      <a class="brand" href="/">${_escapeHtml(appName)}</a>
      <nav>
        <a href="/twistword/privacy-policy/">Privacy Policy</a>
        <a href="/twistword/terms/">Terms of Service</a>
      </nav>
    </header>
    <main class="card">
      <h1>${_escapeHtml(appName)}</h1>
      <p>A single-player, mostly offline word-puzzle game where the rules change every level.</p>
      <div class="btn-row">
        <a class="btn" href="/twistword/privacy-policy/">Privacy Policy</a>
        <a class="btn secondary" href="/twistword/terms/">Terms of Service</a>
      </div>
      <footer>
        Developer: ${_escapeHtml(devName)} | Contact: ${_escapeHtml(email)}
      </footer>
    </main>
  </div>
</body>
</html>
''';
}

String _renderDocHtml({
  required String title,
  required String appName,
  required String bodyHtml,
}) {
  return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${_escapeHtml(title)}</title>
  <style>$_sharedCss</style>
</head>
<body>
  <div class="wrap">
    <header>
      <a class="brand" href="/">${_escapeHtml(appName)}</a>
      <nav>
        <a href="/twistword/privacy-policy/">Privacy Policy</a>
        <a href="/twistword/terms/">Terms of Service</a>
      </nav>
    </header>
    <main class="card">
$bodyHtml
    </main>
  </div>
</body>
</html>
''';
}

String _render404Html({required String appName}) {
  return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${_escapeHtml(appName)} - Page Not Found</title>
  <style>$_sharedCss</style>
</head>
<body>
  <div class="wrap">
    <main class="card">
      <h1>Page Not Found</h1>
      <p>The page you requested could not be found.</p>
      <div class="btn-row">
        <a class="btn" href="/">Back to Home</a>
        <a class="btn secondary" href="/twistword/privacy-policy/">Privacy Policy</a>
      </div>
    </main>
  </div>
</body>
</html>
''';
}

String _siteReadme(String appName) {
  return '''# $appName Legal & `app-ads.txt` Static Site (GitHub Pages)

Before publishing, fill in all placeholders in `legal/legal_config.json` (including `admobPublisherId`) and re-run:

```bash
dart run tool/build_legal.dart
dart run tool/build_legal.dart --check
```

Replace the publisher ID in `app-ads.txt` with the exact line provided in your AdMob console (**Apps > View all apps > app-ads.txt**).

## Option A (Recommended): `<your-username>.github.io`

1. Create a public GitHub repository named **exactly** `<your-username>.github.io`.
2. Copy the **contents** of `legal-site/` into the root of that repository (`index.html`, `twistword/`, `app-ads.txt`, `.nojekyll`, `404.html`).
3. Push to the `main` branch.
4. In GitHub: **Settings > Pages > Build and deployment > Source: Deploy from a branch > Branch: `main` / `(root)`**.
5. Your live URLs will be:
   - Developer website: `https://<your-username>.github.io/`
   - Privacy Policy: `https://<your-username>.github.io/twistword/privacy-policy/`
   - Terms of Service: `https://<your-username>.github.io/twistword/terms/`
   - `app-ads.txt`: `https://<your-username>.github.io/app-ads.txt`

> Why Option A is recommended: AdMob requires `app-ads.txt` to be hosted at the **root of the developer website domain** listed on your Google Play store listing.

## Option B: Any other repository name (Project site)

If you use a repository like `github.com/<username>/twistword-legal`, GitHub Pages serves it under `https://<username>.github.io/twistword-legal/`. The privacy policy and terms pages will work, **but `app-ads.txt` will NOT be at the domain root**, so AdMob will not verify it.

## Where to paste the URLs

- **Google Play Console:**
  - **App content > Privacy policy**: paste your Privacy Policy URL (`.../twistword/privacy-policy/`).
  - **Store presence > Store settings > Developer website**: paste `https://<your-username>.github.io/`.
- **Google AdMob:**
  - **App settings > Privacy policy** (and inside your UMP consent message): paste your Privacy Policy URL.
  - **app-ads.txt**: wait up to ~24 hours after publishing for AdMob to crawl and verify `https://<your-username>.github.io/app-ads.txt`. Note: `github.io` hosting usually works; if AdMob cannot verify `app-ads.txt` on `github.io`, pointing a cheap custom domain to your GitHub Pages site is the fallback.
''';
}
