import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

bool _isForbiddenPictograph(int cp) {
  // Supplemental Symbols and Pictographs, Emoticons, Misc Symbols & Pictographs,
  // Transport & Map, Flags, Dingbats, Misc Symbols, Variation Selectors.
  if (cp >= 0x1F300 && cp <= 0x1FAFF) return true;
  if (cp >= 0x2600 && cp <= 0x27BF) return true;
  if (cp == 0x2B50 || cp == 0x2B55) return true;
  if (cp >= 0x23E9 && cp <= 0x23FA) return true;
  if (cp == 0xFE0F) return true;
  return false;
}

void main() {
  test('No emojis or pictographic glyphs exist in lib/, assets/, or test/', () {
    final violations = <String>[];
    for (final root in const ['lib', 'assets', 'test']) {
      final dir = Directory(root);
      if (!dir.existsSync()) continue;
      for (final entity in dir.listSync(recursive: true)) {
        if (entity is! File) continue;
        final path = entity.path.replaceAll('\\', '/');
        if (!(path.endsWith('.dart') ||
            path.endsWith('.json') ||
            path.endsWith('.txt') ||
            path.endsWith('.md'))) {
          continue;
        }
        final content = entity.readAsStringSync();
        var line = 1;
        for (final cp in content.runes) {
          if (cp == 0x0A) {
            line++;
            continue;
          }
          if (_isForbiddenPictograph(cp)) {
            violations.add(
              '$path:$line (U+${cp.toRadixString(16).toUpperCase()})',
            );
          }
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason:
          'Found forbidden emoji/pictograph glyphs:\n${violations.join('\n')}',
    );
  });
}
