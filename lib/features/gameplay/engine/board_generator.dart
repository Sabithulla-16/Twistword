import '../../../core/utils/seeded_random.dart';
import '../models/models.dart';
import 'dictionary.dart';
import 'letter_generator.dart';
import 'rules.dart';
import 'solver.dart';

class GeneratedBoard {
  const GeneratedBoard({
    required this.board,
    required this.rngState,
    required this.nextTileId,
  });

  final Board board;
  final int rngState;
  final int nextTileId;
}

/// Generates deterministic initial boards validated by [BoardSolver].
abstract final class BoardGenerator {
  static int minWordsForLevel(LevelDef level) => level.chapter == 1 ? 12 : 8;

  static GeneratedBoard generate(LevelDef level, Dictionary dictionary) {
    final rules = RuleSet(RuleRegistry.fromSpecs(level.rules));
    final allowSpecials = level.chapter >= 2;
    final generator = LetterGenerator(
      rules: rules,
      allowSpecials: allowSpecials,
    );
    final rng = SeededRandom(level.seed);
    final minWords = minWordsForLevel(level);
    final size = level.gridSize;
    final totalCells = size * size;
    final minVowels = (totalCells * GameConfig.minVowelRatio).ceil();
    final maxVowels = (totalCells * GameConfig.maxVowelRatio).floor();

    var nextId = 1;
    GeneratedBoard? bestAttempt;
    var bestWordCount = -1;

    final restrictedLetters = [
      for (final r in rules.rules)
        if (r is NoLetterRule) r.letter,
    ];

    for (var attempt = 0; attempt < 50; attempt++) {
      final letters = List<String>.filled(totalCells, '');
      var rareCount = 0;
      var vowelCount = 0;

      for (var i = 0; i < totalCells; i++) {
        final letter = generator.nextLetter(
          rng,
          excludeRare: rareCount >= GameConfig.maxRareLettersOnBoard,
          excludeRestricted: true,
        );
        letters[i] = letter;
        if (GameConfig.rareLetters.contains(letter)) rareCount++;
        if (GameConfig.vowels.contains(letter)) vowelCount++;
      }

      // Enforce vowel ratio [30%, 45%]
      var guard = 0;
      while (vowelCount < minVowels && guard < 40) {
        final idx = rng.nextInt(totalCells);
        if (!GameConfig.vowels.contains(letters[idx])) {
          final v = generator.nextLetter(rng, vowelOnly: true);
          if (!GameConfig.vowels.contains(v)) break;
          letters[idx] = v;
          vowelCount++;
        }
        guard++;
      }
      guard = 0;
      while (vowelCount > maxVowels && guard < 40) {
        final idx = rng.nextInt(totalCells);
        if (GameConfig.vowels.contains(letters[idx])) {
          final c = generator.nextLetter(
            rng,
            vowelOnly: false,
            excludeRare: true,
          );
          letters[idx] = c;
          vowelCount--;
        }
        guard++;
      }

      // Sprinkle <= 2 restricted tiles for visual flavor if no_letter is active
      if (restrictedLetters.isNotEmpty) {
        final flavorCount = rng.nextInt(3); // 0, 1, or 2
        for (var k = 0; k < flavorCount; k++) {
          final idx = rng.nextInt(totalCells);
          letters[idx] = restrictedLetters[k % restrictedLetters.length];
        }
      }

      // Place 0..2 special tiles in chapter 2+
      final specialIndices = <int>{};
      if (allowSpecials) {
        final count = rng.nextInt(GameConfig.maxInitialSpecials + 1);
        for (var k = 0; k < count; k++) {
          specialIndices.add(rng.nextInt(totalCells));
        }
      }

      final startId = nextId;
      final cells = List.generate(size, (r) {
        return List<Tile?>.generate(size, (c) {
          final idx = r * size + c;
          return Tile(
            id: nextId++,
            letter: letters[idx],
            special: specialIndices.contains(idx),
          );
        });
      });

      final board = Board(rows: size, cols: size, cells: cells);
      final words = BoardSolver.findAll(board, rules, dictionary);

      if (words.length > bestWordCount) {
        bestWordCount = words.length;
        bestAttempt = GeneratedBoard(
          board: board,
          rngState: rng.state,
          nextTileId: nextId,
        );
      }

      if (words.length >= minWords) {
        return GeneratedBoard(
          board: board,
          rngState: rng.state,
          nextTileId: nextId,
        );
      }

      // Reset id counter if retrying so IDs stay compact
      nextId = startId;
    }

    return bestAttempt!;
  }
}
