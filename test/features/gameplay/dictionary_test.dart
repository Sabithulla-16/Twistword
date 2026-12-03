import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';

void main() {
  test('Dictionary loads words, checks contains and hasPrefix', () {
    final dict = Dictionary.fromWordList(
      'star\nstone\ntree\na\ntoolongword\n123\n',
      definitions: {'star': 'A celestial body.'},
    );

    expect(dict.wordCount, 3);
    expect(dict.contains('STAR'), isTrue);
    expect(dict.contains('star'), isTrue);
    expect(dict.contains('stone'), isTrue);
    expect(dict.contains('sta'), isFalse);
    expect(dict.hasPrefix('sta'), isTrue);
    expect(dict.hasPrefix('xyz'), isFalse);
    expect(dict.definitionOf('star'), 'A celestial body.');
    expect(dict.definitionOf('stone'), isNull);
  });

  test(
    'Dictionary.loadInIsolate loads full assets/dictionary/words.txt',
    () async {
      final file = File('assets/dictionary/words.txt');
      expect(file.existsSync(), isTrue);
      final raw = await file.readAsString();
      final dict = await Dictionary.loadInIsolate(raw);

      expect(dict.wordCount, greaterThan(50000));
      expect(dict.contains('STAR'), isTrue);
      expect(dict.contains('STONE'), isTrue);
      expect(dict.contains('TWIST'), isTrue);
      expect(dict.contains('ZZZZZ'), isFalse);
    },
  );
}
