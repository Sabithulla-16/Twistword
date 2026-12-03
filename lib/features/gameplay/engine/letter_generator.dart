import '../../../core/utils/seeded_random.dart';
import '../models/models.dart';
import 'rules.dart';

/// Deterministic frequency-weighted letter & tile generator.
class LetterGenerator {
  LetterGenerator({required this.rules, required this.allowSpecials});

  final RuleSet rules;
  final bool allowSpecials;

  Set<String> get _restrictedLetters {
    final set = <String>{};
    for (final r in rules.rules) {
      if (r is NoLetterRule) set.add(r.letter);
    }
    return set;
  }

  /// Picks a single letter respecting [GameConfig.letterWeights] and optional
  /// filters for vowels/consonants/rare-letters/restricted-letters.
  String nextLetter(
    SeededRandom rng, {
    bool? vowelOnly,
    bool excludeRare = false,
    bool excludeRestricted = true,
  }) {
    final restricted = excludeRestricted
        ? _restrictedLetters
        : const <String>{};
    final candidates = <(String, double)>[];
    var totalWeight = 0.0;

    for (final entry in GameConfig.letterWeights.entries) {
      final letter = entry.key;
      if (restricted.contains(letter)) continue;
      if (excludeRare && GameConfig.rareLetters.contains(letter)) continue;
      final isVowel = GameConfig.vowels.contains(letter);
      if (vowelOnly == true && !isVowel) continue;
      if (vowelOnly == false && isVowel) continue;

      candidates.add((letter, entry.value));
      totalWeight += entry.value;
    }

    if (candidates.isEmpty || totalWeight <= 0) {
      return vowelOnly == true ? 'A' : 'T';
    }

    var roll = rng.nextDouble() * totalWeight;
    for (final (letter, weight) in candidates) {
      roll -= weight;
      if (roll <= 0) return letter;
    }
    return candidates.last.$1;
  }

  /// Generates a replacement tile for refill.
  Tile nextRefillTile(
    SeededRandom rng, {
    required int tileId,
    bool excludeRare = false,
  }) {
    final letter = nextLetter(
      rng,
      excludeRare: excludeRare,
      excludeRestricted: true,
    );
    final isSpecial =
        allowSpecials && rng.nextDouble() < GameConfig.specialChance;
    return Tile(id: tileId, letter: letter, special: isSpecial);
  }
}
