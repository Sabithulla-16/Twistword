import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';
import 'package:twistword/features/gameplay/engine/level_loader.dart';
import 'package:twistword/features/gameplay/engine/rules.dart';

void main() {
  test(
    'All ${ChapterInfo.totalLevels} levels in assets/levels/levels.json parse, are satisfiable, and introduce rules solo first',
    () async {
      final dictRaw = await File('assets/dictionary/words.txt').readAsString();
      final dict = Dictionary.fromWordList(dictRaw);
      final raw = await File('assets/levels/levels.json').readAsString();
      final levels = LevelLoader.parseAndValidate(raw);

      expect(levels.length, ChapterInfo.totalLevels);
      expect(levels.first.id, 1);
      expect(levels.last.id, ChapterInfo.totalLevels);
      for (var ch = 1; ch <= 5; ch++) {
        expect(
          levels.where((l) => l.chapter == ch).length,
          ChapterInfo.levelsPerChapter,
        );
      }

      final seenKeys = <String>{};
      for (final level in levels) {
        expect(level.seed, 1000 + level.id * 7919);
        final ruleSet = RuleSet(RuleRegistry.fromSpecs(level.rules));
        expect(
          ruleSet.isSatisfiable(dict, gridSize: level.gridSize),
          isTrue,
          reason: 'Level ${level.id} rules are not satisfiable',
        );

        // Every new rule/parameter key must first appear in a solo level with introRuleId.
        for (final r in ruleSet.rules) {
          if (!seenKeys.contains(r.introKey)) {
            expect(
              ruleSet.rules.length,
              1,
              reason:
                  'Level ${level.id} introduces ${r.introKey} in a combo instead of solo',
            );
            expect(
              level.introRuleId,
              r.id,
              reason: 'Level ${level.id} missing introRuleId for ${r.introKey}',
            );
            seenKeys.add(r.introKey);
          }
        }
      }
    },
  );
}
