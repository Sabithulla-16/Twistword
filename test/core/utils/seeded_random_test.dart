import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/utils/seeded_random.dart';

void main() {
  test('SeededRandom is deterministic for identical seeds', () {
    final a = SeededRandom(123456);
    final b = SeededRandom(123456);

    for (var i = 0; i < 100; i++) {
      expect(a.nextInt(1000), b.nextInt(1000));
      expect(a.nextDouble(), b.nextDouble());
    }
  });

  test('SeededRandom state save/restore reproduces exact sequence', () {
    final rng = SeededRandom(7919);
    for (var i = 0; i < 10; i++) {
      rng.nextUint32();
    }
    final savedState = rng.state;
    final expected = [for (var i = 0; i < 20; i++) rng.nextInt(500)];

    final restored = SeededRandom(0)..state = savedState;
    final actual = [for (var i = 0; i < 20; i++) restored.nextInt(500)];
    expect(actual, expected);
  });

  test('SeededRandom shuffle is deterministic', () {
    final a = SeededRandom(42);
    final b = SeededRandom(42);
    final listA = ['A', 'B', 'C', 'D', 'E', 'F'];
    final listB = ['A', 'B', 'C', 'D', 'E', 'F'];
    a.shuffle(listA);
    b.shuffle(listB);
    expect(listA, listB);
  });
}
