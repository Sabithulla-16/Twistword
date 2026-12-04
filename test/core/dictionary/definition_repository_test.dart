import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/dictionary/definition_repository.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';

void main() {
  test(
    'Every word in strict words.txt has a real WordNet definition (<10ms lookup)',
    () async {
      final bytes = await File('assets/dictionary/meanings.twd').readAsBytes();
      final repo = DefinitionRepository()..loadFromBytes(bytes);
      expect(repo.isLoaded, isTrue);
      expect(repo.blockCount, greaterThan(200));

      final wordsRaw = await File('assets/dictionary/words.txt').readAsString();
      final dict = Dictionary.fromWordList(wordsRaw);
      expect(dict.wordCount, 53929);

      // Verify 100% of dictionary words have a real definition (no fallback).
      for (final w in dict.words) {
        final def = repo.lookup(w);
        expect(def, isNotNull, reason: 'Missing meaning for $w');
        expect(def!.pos, isNotEmpty);
        expect(def.meaning, isNotEmpty);
        expect(def.meaning.length, lessThanOrEqualTo(110));
        expect(def.meaning, isNot('A valid English word.'));
      }

      // Single lookup timing check (< 10 ms)
      final sw = Stopwatch()..start();
      final star = repo.lookup('STAR');
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(10));
      expect(star, isNotNull);

      // Common words and inflections accepted
      for (final w in ['CAT', 'DOGS', 'RUNNING', 'PLAYED', 'BETTER', 'WENT']) {
        expect(dict.contains(w), isTrue, reason: '$w should be accepted');
        expect(repo.lookup(w), isNotNull, reason: '$w should have meaning');
      }

      // Junk, abbreviations, proper nouns rejected
      for (final junk in ['AAA', 'ZZZZZ', 'QXZ', 'USA', 'FBI', 'LONDON']) {
        expect(dict.contains(junk), isFalse, reason: '$junk must be rejected');
      }
    },
  );
}
