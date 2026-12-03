import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';

void main() {
  test(
    'All 30 levels in assets/levels/levels.json parse and resolve rules',
    () async {
      final raw = await File('assets/levels/levels.json').readAsString();
      final levels = LevelLoader.parseAndValidate(raw);

      expect(levels.length, 30);
      expect(levels.first.id, 1);
      expect(levels.last.id, 30);
      expect(levels.where((l) => l.chapter == 1).length, 10);
      expect(levels.where((l) => l.chapter == 2).length, 10);
      expect(levels.where((l) => l.chapter == 3).length, 10);
    },
  );
}
