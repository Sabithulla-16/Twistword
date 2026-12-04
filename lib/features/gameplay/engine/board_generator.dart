import 'dart:isolate';

import '../../../core/utils/seeded_random.dart';
import '../models/models.dart';
import 'dictionary.dart';
import 'letter_generator.dart';
import 'rules.dart';
import 'scoring.dart';

class GeneratedBoard {
  GeneratedBoard({
    required this.board,
    required this.rngState,
    required this.nextTileId,
    required List<PlantedWord> plantedSolution,
    required this.plantedCount,
    required this.maxMoves,
    required this.star3MaxMoves,
    required this.star2MaxMoves,
  }) : plantedSolution = List.unmodifiable(plantedSolution);

  final Board board;
  final int rngState;
  final int nextTileId;
  final List<PlantedWord> plantedSolution;
  final int plantedCount;
  final int maxMoves;
  final int star3MaxMoves;
  final int star2MaxMoves;
}

/// Generates deterministic pre-planted boards with no refill.
/// Every level plants `K` valid, non-overlapping, contiguous-path words that
/// satisfy all active rules and reach the level goal.
abstract final class BoardGenerator {
  static const List<(int, int)> _dirs8 = [
    (-1, -1),
    (-1, 0),
    (-1, 1),
    (0, -1),
    (0, 1),
    (1, -1),
    (1, 0),
    (1, 1),
  ];

  static const List<(int, int)> _dirs4 = [(-1, 0), (0, -1), (0, 1), (1, 0)];

  /// Set to `false` in fake-async widget tests so `pumpAndSettle` does not
  /// wait on OS isolate ports. Production always runs in a background isolate.
  static bool runInIsolate = true;

  /// Runs [generate] in a background isolate without serializing the Trie.
  static Future<GeneratedBoard> generateAsync(
    LevelDef level,
    Dictionary dictionary,
  ) {
    if (!runInIsolate) {
      return Future.value(generate(level, dictionary));
    }
    final words = dictionary.words;
    final commonSet = dictionary.commonWords.toSet();
    return Isolate.run(() => _generateFromLists(level, words, commonSet));
  }

  static GeneratedBoard generate(LevelDef level, Dictionary dictionary) {
    final commonSet = dictionary.commonWords.toSet();
    return _generateFromLists(level, dictionary.words, commonSet);
  }

  static GeneratedBoard _generateFromLists(
    LevelDef level,
    List<String> allWords,
    Set<String> commonSet,
  ) {
    final rules = RuleSet(RuleRegistry.fromSpecs(level.rules));
    final allowSpecials = level.chapter >= 2;
    final generator = LetterGenerator(
      rules: rules,
      allowSpecials: allowSpecials,
    );
    final size = level.gridSize;
    final totalCells = size * size;
    final maxPathLen = _maxPlantableLength(rules, size);
    final minWordLen = switch (level.goal) {
      WordsGoal(:final minLength) =>
        minLength > GameConfig.minWordLength
            ? minLength
            : GameConfig.minWordLength,
      _ => GameConfig.minWordLength,
    };

    // Build candidate pools (preferring common words).
    final commonPool = <String>[];
    final uncommonPool = <String>[];
    for (final w in allWords) {
      if (w.length < minWordLen || w.length > maxPathLen) continue;
      if (!rules.isWordAllowed(w)) continue;
      if (commonSet.contains(w)) {
        commonPool.add(w);
      } else {
        uncommonPool.add(w);
      }
    }

    final dummyCells = List.generate(
      size,
      (r) => List<Tile?>.generate(
        size,
        (c) => Tile(id: r * size + c + 1, letter: 'A'),
      ),
    );
    final dummyBoard = Board(rows: size, cols: size, cells: dummyCells);

    final rng = SeededRandom(level.seed);
    final kRange = _candidateKValues(level);

    for (final k in kRange) {
      for (var attempt = 0; attempt < 40; attempt++) {
        final chosenWords = _pickWords(
          k: k,
          goal: level.goal,
          rules: rules,
          commonPool: commonPool,
          uncommonPool: uncommonPool,
          rng: rng,
          maxTotalCells: totalCells - 2,
        );
        if (chosenWords == null) continue;

        final placed = _placeWords(
          words: chosenWords,
          size: size,
          rules: rules,
          dummyBoard: dummyBoard,
          rng: rng,
        );
        if (placed == null) continue;

        final board = _fillBoard(
          size: size,
          placed: placed,
          rules: rules,
          generator: generator,
          allowSpecials: allowSpecials,
          rng: rng,
        );

        // All K planted words are intact, disjoint, rule-compliant, and meet goal.
        final maxMoves = k + GameConfig.moveSlackForChapter(level.chapter);
        return GeneratedBoard(
          board: board,
          rngState: rng.state,
          nextTileId: totalCells + 1,
          plantedSolution: placed,
          plantedCount: k,
          maxMoves: maxMoves,
          star3MaxMoves: k,
          star2MaxMoves: k + 1,
        );
      }
    }

    // Fallback: relax word-count K and plant as many valid words as fit.
    final fallbackWords = _pickFallbackWords(
      commonPool: commonPool,
      uncommonPool: uncommonPool,
      rules: rules,
      rng: rng,
    );
    final placed =
        _placeWords(
          words: fallbackWords,
          size: size,
          rules: rules,
          dummyBoard: dummyBoard,
          rng: rng,
        ) ??
        const <PlantedWord>[];
    final board = _fillBoard(
      size: size,
      placed: placed,
      rules: rules,
      generator: generator,
      allowSpecials: allowSpecials,
      rng: rng,
    );
    final k = placed.isEmpty ? 3 : placed.length;
    return GeneratedBoard(
      board: board,
      rngState: rng.state,
      nextTileId: totalCells + 1,
      plantedSolution: placed,
      plantedCount: k,
      maxMoves: k + GameConfig.moveSlackForChapter(level.chapter),
      star3MaxMoves: k,
      star2MaxMoves: k + 1,
    );
  }

  /// Re-plants [remainingWords] into the unstruck cells of [board] without
  /// moving or modifying any struck tiles. Returns `null` if fragmented.
  static Board? replantUnstruck({
    required Board board,
    required List<PlantedWord> remainingWords,
    required RuleSet rules,
    required LetterGenerator generator,
    required SeededRandom rng,
  }) {
    final size = board.rows;
    final struckMask = List.generate(
      size,
      (r) => List<bool>.generate(
        board.cols,
        (c) => board.cells[r][c]?.struck ?? false,
      ),
    );
    final dummyBoard = board;

    final wordsToPlace = [for (final pw in remainingWords) pw.word]
      ..sort((a, b) => b.length.compareTo(a.length));

    for (var attempt = 0; attempt < 20; attempt++) {
      final used = [
        for (var r = 0; r < size; r++) List<bool>.from(struckMask[r]),
      ];
      final placed = <PlantedWord>[];
      var ok = true;

      for (final word in wordsToPlace) {
        final path = _placeSingleWord(
          word: word,
          size: size,
          used: used,
          rules: rules,
          dummyBoard: dummyBoard,
          rng: rng,
        );
        if (path == null) {
          ok = false;
          break;
        }
        for (final p in path) {
          used[p.row][p.col] = true;
        }
        placed.add(PlantedWord(word: word, path: path));
      }

      if (!ok) continue;

      // Collect existing unstruck tiles' specials & letters for remaining cells.
      final freeTiles = <Tile>[];
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < board.cols; c++) {
          final t = board.cells[r][c];
          if (t != null && !t.struck) {
            freeTiles.add(t);
          }
        }
      }

      // Build new cells keeping struck tiles untouched.
      final cells = board.toMutableCells();
      final placedCoords = <Position, String>{};
      for (final pw in placed) {
        for (var i = 0; i < pw.path.length; i++) {
          placedCoords[pw.path[i]] = pw.word[i];
        }
      }

      var tileIdx = 0;
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < board.cols; c++) {
          if (struckMask[r][c]) continue;
          final pos = Position(r, c);
          final existing = freeTiles[tileIdx++];
          final letter =
              placedCoords[pos] ??
              generator.nextLetter(rng, excludeRestricted: true);
          cells[r][c] = existing.copyWith(letter: letter, struck: false);
        }
      }
      return board.copyWithCells(cells);
    }

    return null;
  }

  static int _maxPlantableLength(RuleSet rules, int size) {
    var maxLen = rules.maxWordLength;
    for (final r in rules.rules) {
      if (r.id == 'downward_only' || r.id == 'rightward_only') {
        if (size < maxLen) maxLen = size;
      }
    }
    return maxLen;
  }

  static List<int> _candidateKValues(LevelDef level) {
    return switch (level.goal) {
      WordsGoal(:final count) => [count],
      ScoreGoal() => [for (var k = 2; k <= 9; k++) k],
      CombinedGoal(:final wordCount) => [
        for (var k = wordCount; k <= 9; k++) k,
      ],
    };
  }

  static List<String>? _pickWords({
    required int k,
    required Goal goal,
    required RuleSet rules,
    required List<String> commonPool,
    required List<String> uncommonPool,
    required SeededRandom rng,
    required int maxTotalCells,
  }) {
    final pool = commonPool.length >= k * 3
        ? commonPool
        : [...commonPool, ...uncommonPool];
    if (pool.length < k) return null;

    // For ScoreGoal, prefer 4-6 letter words when target is higher.
    final preferredPool = switch (goal) {
      ScoreGoal(:final target) when target >= 140 =>
        pool.where((w) => w.length >= 4).toList(),
      CombinedGoal(:final targetScore) when targetScore >= 140 =>
        pool.where((w) => w.length >= 4).toList(),
      _ => pool,
    };
    final source = preferredPool.length >= k * 2 ? preferredPool : pool;

    for (var tries = 0; tries < 25; tries++) {
      final picked = <String>[];
      var totalLen = 0;
      var totalScore = 0;

      for (var step = 0; step < k * 8 && picked.length < k; step++) {
        final candidate = source[rng.nextInt(source.length)];
        if (picked.contains(candidate)) continue;
        if (totalLen + candidate.length > maxTotalCells) continue;

        var prefixConflict = false;
        for (final existing in picked) {
          if (existing.startsWith(candidate) ||
              candidate.startsWith(existing)) {
            prefixConflict = true;
            break;
          }
        }
        if (prefixConflict) continue;

        picked.add(candidate);
        totalLen += candidate.length;
        totalScore += Scoring.scoreWord(candidate, rules: rules);
      }

      if (picked.length < k) continue;

      final goalOk = switch (goal) {
        ScoreGoal(:final target) => totalScore >= target,
        WordsGoal(:final count, :final minLength) =>
          picked.where((w) => w.length >= minLength).length >= count,
        CombinedGoal(:final targetScore, :final wordCount) =>
          totalScore >= targetScore && picked.length >= wordCount,
      };
      if (goalOk) {
        picked.sort((a, b) => b.length.compareTo(a.length));
        return picked;
      }
    }
    return null;
  }

  static List<String> _pickFallbackWords({
    required List<String> commonPool,
    required List<String> uncommonPool,
    required RuleSet rules,
    required SeededRandom rng,
  }) {
    final pool = commonPool.isNotEmpty ? commonPool : uncommonPool;
    if (pool.isEmpty) return const [];
    final picked = <String>[];
    for (var i = 0; i < 20 && picked.length < 3; i++) {
      final w = pool[rng.nextInt(pool.length)];
      if (!picked.contains(w)) picked.add(w);
    }
    return picked;
  }

  static List<PlantedWord>? _placeWords({
    required List<String> words,
    required int size,
    required RuleSet rules,
    required Board dummyBoard,
    required SeededRandom rng,
  }) {
    final used = List.generate(size, (_) => List<bool>.filled(size, false));
    final placed = <PlantedWord>[];

    for (final word in words) {
      final path = _placeSingleWord(
        word: word,
        size: size,
        used: used,
        rules: rules,
        dummyBoard: dummyBoard,
        rng: rng,
      );
      if (path == null) return null;
      for (final p in path) {
        used[p.row][p.col] = true;
      }
      placed.add(PlantedWord(word: word, path: path));
    }
    return placed;
  }

  static List<Position>? _placeSingleWord({
    required String word,
    required int size,
    required List<List<bool>> used,
    required RuleSet rules,
    required Board dummyBoard,
    required SeededRandom rng,
  }) {
    final dirs = rules.allowDiagonals ? _dirs8 : _dirs4;
    final freeCells = <Position>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (!used[r][c]) freeCells.add(Position(r, c));
      }
    }
    _shuffleList(freeCells, rng);

    for (final start in freeCells) {
      if (!rules.canExtend(const [], start, dummyBoard)) continue;
      final path = <Position>[start];
      used[start.row][start.col] = true;
      var steps = 0;

      bool walk() {
        if (path.length == word.length) return true;
        if (steps++ > 80) return false;
        final cur = path.last;
        final neighbors = <(int, int)>[];
        for (final (dr, dc) in dirs) {
          final nr = cur.row + dr;
          final nc = cur.col + dc;
          if (nr < 0 || nr >= size || nc < 0 || nc >= size) continue;
          if (used[nr][nc]) continue;
          final nextPos = Position(nr, nc);
          if (!rules.canExtend(path, nextPos, dummyBoard)) continue;
          neighbors.add((nr, nc));
        }
        _shuffleList(neighbors, rng);
        for (final (nr, nc) in neighbors) {
          final nextPos = Position(nr, nc);
          used[nr][nc] = true;
          path.add(nextPos);
          if (walk()) return true;
          path.removeLast();
          used[nr][nc] = false;
        }
        return false;
      }

      if (walk()) {
        // Leave `used` clean for caller to mark if desired, or restore here.
        for (final p in path) {
          used[p.row][p.col] = false;
        }
        return List<Position>.unmodifiable(path);
      }
      used[start.row][start.col] = false;
    }
    return null;
  }

  static Board _fillBoard({
    required int size,
    required List<PlantedWord> placed,
    required RuleSet rules,
    required LetterGenerator generator,
    required bool allowSpecials,
    required SeededRandom rng,
  }) {
    final totalCells = size * size;
    final letters = List<String>.filled(totalCells, '');
    final isPlanted = List<bool>.filled(totalCells, false);

    for (final pw in placed) {
      for (var i = 0; i < pw.path.length; i++) {
        final p = pw.path[i];
        final idx = p.row * size + p.col;
        letters[idx] = pw.word[i];
        isPlanted[idx] = true;
      }
    }

    var rareCount = 0;
    var vowelCount = 0;
    for (var i = 0; i < totalCells; i++) {
      if (isPlanted[i]) {
        if (GameConfig.rareLetters.contains(letters[i])) rareCount++;
        if (GameConfig.vowels.contains(letters[i])) vowelCount++;
      }
    }

    final fillerIndices = <int>[];
    for (var i = 0; i < totalCells; i++) {
      if (isPlanted[i]) continue;
      fillerIndices.add(i);
      final letter = generator.nextLetter(
        rng,
        excludeRare: rareCount >= GameConfig.maxRareLettersOnBoard,
        excludeRestricted: true,
      );
      letters[i] = letter;
      if (GameConfig.rareLetters.contains(letter)) rareCount++;
      if (GameConfig.vowels.contains(letter)) vowelCount++;
    }

    final minVowels = (totalCells * GameConfig.minVowelRatio).ceil();
    final maxVowels = (totalCells * GameConfig.maxVowelRatio).floor();

    if (fillerIndices.isNotEmpty) {
      var guard = 0;
      while (vowelCount < minVowels && guard < 60) {
        final idx = fillerIndices[rng.nextInt(fillerIndices.length)];
        if (!GameConfig.vowels.contains(letters[idx])) {
          final v = generator.nextLetter(rng, vowelOnly: true);
          if (!GameConfig.vowels.contains(v)) break;
          letters[idx] = v;
          vowelCount++;
        }
        guard++;
      }
      guard = 0;
      while (vowelCount > maxVowels && guard < 60) {
        final idx = fillerIndices[rng.nextInt(fillerIndices.length)];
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
    }

    // Sprinkle <= 2 restricted tiles on filler cells for visual flavor.
    final restrictedLetters = [
      for (final r in rules.rules)
        if (r is NoLetterRule) r.letter,
    ];
    if (restrictedLetters.isNotEmpty && fillerIndices.isNotEmpty) {
      final flavorCount = rng.nextInt(3); // 0, 1, or 2
      for (var k = 0; k < flavorCount; k++) {
        final idx = fillerIndices[rng.nextInt(fillerIndices.length)];
        letters[idx] = restrictedLetters[k % restrictedLetters.length];
      }
    }

    final specialIndices = <int>{};
    if (allowSpecials) {
      final count = rng.nextInt(GameConfig.maxInitialSpecials + 1);
      for (var k = 0; k < count; k++) {
        final idx = rng.nextInt(totalCells);
        if (!restrictedLetters.contains(letters[idx])) {
          specialIndices.add(idx);
        }
      }
    }

    var id = 1;
    final cells = List.generate(size, (r) {
      return List<Tile?>.generate(size, (c) {
        final idx = r * size + c;
        return Tile(
          id: id++,
          letter: letters[idx],
          special: specialIndices.contains(idx),
        );
      });
    });

    return Board(rows: size, cols: size, cells: cells);
  }

  static void _shuffleList<T>(List<T> list, SeededRandom rng) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }
}
