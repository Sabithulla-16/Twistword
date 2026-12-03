/// Deterministic 32-bit PRNG (mulberry32) with serializable integer [state]
/// so game snapshots can save and restore exact RNG sequences.
class SeededRandom {
  SeededRandom(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  int get state => _state;
  set state(int value) => _state = value & 0xFFFFFFFF;

  /// Returns a 32-bit unsigned integer in `[0, 0xFFFFFFFF]`.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = _imul(t ^ (t >> 15), t | 1);
    t ^= t + _imul(t ^ (t >> 7), t | 61);
    return (t ^ (t >> 14)) & 0xFFFFFFFF;
  }

  /// Returns a double in `[0.0, 1.0)`.
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Returns an integer in `[0, max)`.
  int nextInt(int max) {
    if (max <= 0) throw RangeError.value(max, 'max', 'Must be positive');
    return nextUint32() % max;
  }

  /// Fisher-Yates in-place shuffle.
  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = items[i];
      items[i] = items[j];
      items[j] = tmp;
    }
  }

  /// Exact 32-bit integer multiplication without 64-bit overflow drift.
  static int _imul(int a, int b) {
    final aHi = (a >> 16) & 0xFFFF;
    final aLo = a & 0xFFFF;
    final bHi = (b >> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final low = aLo * bLo;
    final mid = ((aHi * bLo + aLo * bHi) & 0xFFFF) << 16;
    return (low + mid) & 0xFFFFFFFF;
  }
}
