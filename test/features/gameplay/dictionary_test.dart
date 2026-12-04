import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/features/gameplay/engine/dictionary.dart';

void main() {
  test('Dictionary loads words, commonness, checks contains and hasPrefix', () {
    final dict = Dictionary.fromWordList(
      'star\t1\nstone\t1\nzythum\t0\na\ntoolongword\n123\n',
      definitions: {'star': 'A celestial body.'},
    );

    expect(dict.wordCount, 3);
    expect(dict.contains('STAR'), isTrue);
    expect(dict.contains('star'), isTrue);
    expect(dict.contains('stone'), isTrue);
    expect(dict.contains('zythum'), isTrue);
    expect(dict.isCommon('star'), isTrue);
    expect(dict.isCommon('zythum'), isFalse);
    expect(dict.commonWords, ['STAR', 'STONE']);
    expect(dict.contains('sta'), isFalse);
    expect(dict.hasPrefix('sta'), isTrue);
    expect(dict.hasPrefix('xyz'), isFalse);
    expect(dict.definitionOf('star'), 'A celestial body.');
    expect(dict.definitionOf('stone'), isNull);
  });

  test(
    'Dictionary.loadInIsolate loads full strict assets/dictionary/words.txt',
    () async {
      final file = File('assets/dictionary/words.txt');
      expect(file.existsSync(), isTrue);
      final raw = await file.readAsString();
      final dict = await Dictionary.loadInIsolate(raw);

      expect(dict.wordCount, 53929);
      expect(dict.commonWords.length, greaterThan(30000));
      expect(dict.contains('STAR'), isTrue);
      expect(dict.contains('STONE'), isTrue);
      expect(dict.contains('TWIST'), isTrue);
      expect(dict.contains('DOGS'), isTrue);
      expect(dict.contains('RUNNING'), isTrue);
      expect(dict.contains('AAA'), isFalse);
      expect(dict.contains('USA'), isFalse);
      expect(dict.contains('ZZZZZ'), isFalse);
    },
  );
}
