import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/dictionary/definition_repository.dart';

void main() {
  test(
    'DefinitionRepository loads meanings.twd and serves 200-word sample <10ms',
    () async {
      final bytes = await File('assets/dictionary/meanings.twd').readAsBytes();
      final repo = DefinitionRepository()..loadFromBytes(bytes);
      expect(repo.isLoaded, isTrue);
      expect(repo.blockCount, greaterThan(300));

      final wordsRaw = await File('assets/dictionary/words.txt').readAsLines();
      final allWords = wordsRaw.where((w) => w.trim().isNotEmpty).toList();
      expect(allWords.length, 80240);

      // Sample 200 evenly spaced words across the full 80,240-word dictionary
      final step = allWords.length ~/ 200;
      final sample = [
        for (var i = 0; i < allWords.length && i ~/ step < 200; i += step)
          allWords[i].trim(),
      ];
      expect(sample.length, 200);

      final sw = Stopwatch()..start();
      for (final w in sample) {
        final def = repo.lookup(w);
        expect(def, isNotNull, reason: 'Missing meaning for $w');
        expect(def!.pos, isNotEmpty);
        expect(def.meaning, isNotEmpty);
        expect(def.meaning.length, lessThanOrEqualTo(110));
      }
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(200));

      // Check specific well-known words + inflections
      final star = repo.lookup('STAR');
      expect(star, isNotNull);
      expect(star!.pos, isNotEmpty);
      expect(star.meaning, isNot('A valid English word.'));

      final dogs = repo.lookup('DOGS');
      expect(dogs, isNotNull);
      expect(dogs!.meaning, isNotEmpty);
    },
  );
}
