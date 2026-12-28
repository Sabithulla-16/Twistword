import '../../../core/utils/seeded_random.dart';
import '../models/models.dart';
import 'board_generator.dart';
import 'dictionary.dart';
import 'letter_generator.dart';
import 'rules.dart';
import 'scoring.dart';
import 'selection_logic.dart';
import 'solver.dart';
import 'word_validity.dart';

enum HintOutcomeType {
  revealed,
  deadEndBacktrack,
  noCharges,
  noWordsAvailable,
  wordAlreadyComplete,
}

class HintOutcome {
  const HintOutcome({
    required this.type,
    this.revealedTiles = const [],
    this.startOrder = 1,
    this.message,
    this.consumedCharge = false,
  });

  final HintOutcomeType type;
  final List<Position> revealedTiles;
  final int startOrder;
  final String? message;
  final bool consumedCharge;
}

class ShuffleResult {
  const ShuffleResult({required this.success, this.message});

  final bool success;
  final String? message;
}

/// Pure-Dart authoritative game engine for a single TwistWord level.
/// Uses pre-planted words and struck tiles with no gravity or refill.
class GameEngine {
  GameEngine({
    required this.level,
    required this.dictionary,
    GameSnapshot? resumeSnapshot,
    Board? initialBoardOverride,
    GeneratedBoard? generatedBoardOverride,
  }) : rules = RuleSet(RuleRegistry.fromSpecs(level.rules)),
       _generator = LetterGenerator(
         rules: RuleSet(RuleRegistry.fromSpecs(level.rules)),
         allowSpecials: level.chapter >= 2,
       ) {
    if (resumeSnapshot != null) {
      _board = resumeSnapshot.board;
      _score = resumeSnapshot.score;
      _movesLeft = resumeSnapshot.movesLeft;
      _foundWords.addAll(
        resumeSnapshot.foundWords.where((w) => dictionary.contains(w)),
      );
      _bestWord = resumeSnapshot.bestWord;
      _bestWordScore = resumeSnapshot.bestWordScore;
      _rng = SeededRandom(0)..state = resumeSnapshot.rngState;
      _nextTileId = resumeSnapshot.nextTileId;
      _hintsLeft = resumeSnapshot.hintsLeft;
      _adRefillsUsed = resumeSnapshot.adRefillsUsed;
      _shuffleAdRefillsUsed = resumeSnapshot.shuffleAdRefillsUsed;
      _paidHintsLeft = resumeSnapshot.paidHintsLeft.clamp(
        0,
        resumeSnapshot.hintsLeft,
      );
      _paidShufflesLeft = resumeSnapshot.paidShufflesLeft.clamp(
        0,
        resumeSnapshot.shufflesLeft,
      );
      _paidUndosLeft = resumeSnapshot.paidUndosLeft.clamp(
        0,
        resumeSnapshot.undosLeft,
      );
      _paidRefunded = resumeSnapshot.paidRefunded;
      _shufflesLeft = resumeSnapshot.shufflesLeft;
      _undosLeft = resumeSnapshot.undosLeft;
      _plantedSolution = List<PlantedWord>.from(resumeSnapshot.plantedSolution);
      _effectiveMaxMoves = resumeSnapshot.derivedMaxMoves ?? level.maxMoves;
      _effectiveStar3MaxMoves =
          resumeSnapshot.derivedStar3MaxMoves ??
          level.star3MaxMoves ??
          (_effectiveMaxMoves - 2).clamp(1, _effectiveMaxMoves);
      _effectiveStar2MaxMoves =
          resumeSnapshot.derivedStar2MaxMoves ??
          level.star2MaxMoves ??
          (_effectiveMaxMoves - 1).clamp(1, _effectiveMaxMoves);
      _undoStack
        ..clear()
        ..addAll(resumeSnapshot.undoStack.take(3));
      _recomputeNoWayForward();
    } else if (initialBoardOverride != null) {
      _board = initialBoardOverride;
      _score = 0;
      _effectiveMaxMoves = level.maxMoves;
      _effectiveStar3MaxMoves =
          level.star3MaxMoves ??
          (_effectiveMaxMoves - 2).clamp(1, _effectiveMaxMoves);
      _effectiveStar2MaxMoves =
          level.star2MaxMoves ??
          (_effectiveMaxMoves - 1).clamp(1, _effectiveMaxMoves);
      _movesLeft = _effectiveMaxMoves;
      _bestWord = '';
      _bestWordScore = 0;
      _rng = SeededRandom(level.seed);
      _nextTileId = initialBoardOverride.rows * initialBoardOverride.cols + 1;
      _hintsLeft = GameConfig.freeHintsPerLevel;
      _adRefillsUsed = 0;
      _shuffleAdRefillsUsed = 0;
      _paidHintsLeft = 0;
      _paidShufflesLeft = 0;
      _paidUndosLeft = 0;
      _paidRefunded = false;
      _shufflesLeft = GameConfig.shufflesPerLevel;
      _undosLeft = GameConfig.undosPerLevel;
      _plantedSolution = const [];
      _isNoWayForward = false;
    } else {
      _initFresh(generatedBoardOverride);
    }
  }

  final LevelDef level;
  final Dictionary dictionary;
  final RuleSet rules;
  final LetterGenerator _generator;

  late Board _board;
  late int _score;
  late int _movesLeft;
  late int _effectiveMaxMoves;
  late int _effectiveStar3MaxMoves;
  late int _effectiveStar2MaxMoves;
  final List<String> _foundWords = [];
  late String _bestWord;
  late int _bestWordScore;
  late SeededRandom _rng;
  late int _nextTileId;
  late int _hintsLeft;
  late int _adRefillsUsed;
  late int _shuffleAdRefillsUsed;
  late int _paidHintsLeft;
  late int _paidShufflesLeft;
  late int _paidUndosLeft;
  late bool _paidRefunded;
  late int _shufflesLeft;
  late int _undosLeft;
  List<PlantedWord> _plantedSolution = const [];
  final List<GameSnapshot> _undoStack = [];
  SolvedWord? _hintTarget;
  int _hintRevealedCount = 0;
  bool _isNoWayForward = false;

  Board get board => _board;
  int get score => _score;
  int get movesLeft => _movesLeft;
  int get effectiveMaxMoves => _effectiveMaxMoves;
  int get effectiveStar3MaxMoves => _effectiveStar3MaxMoves;
  int get effectiveStar2MaxMoves => _effectiveStar2MaxMoves;
  int get movesUsed => _effectiveMaxMoves - _movesLeft;
  List<String> get foundWords => List.unmodifiable(_foundWords);
  List<PlantedWord> get plantedSolution => List.unmodifiable(_plantedSolution);
  String get bestWord => _bestWord;
  int get bestWordScore => _bestWordScore;
  int get hintsLeft => _hintsLeft;
  int get adRefillsUsed => _adRefillsUsed;
  int get shuffleAdRefillsUsed => _shuffleAdRefillsUsed;
  int get paidHintsLeft => _paidHintsLeft;
  int get paidShufflesLeft => _paidShufflesLeft;
  int get paidUndosLeft => _paidUndosLeft;
  bool get paidRefunded => _paidRefunded;
  int get adRefillsRemaining =>
      (GameConfig.maxAdRefillsPerLevel - _adRefillsUsed).clamp(
        0,
        GameConfig.maxAdRefillsPerLevel,
      );
  int get shuffleAdRefillsRemaining =>
      (GameConfig.maxShuffleAdRefillsPerLevel - _shuffleAdRefillsUsed).clamp(
        0,
        GameConfig.maxShuffleAdRefillsPerLevel,
      );
  bool get canRefillHintsViaAd => _hintsLeft <= 0 && adRefillsRemaining > 0;
  int get shufflesLeft => _shufflesLeft;
  int get undosLeft => _undosLeft;
  bool get hasUndoMove => _undoStack.isNotEmpty;
  bool get canUndo => _undosLeft > 0 && _undoStack.isNotEmpty;
  SolvedWord? get hintTarget => _hintTarget;
  int get hintRevealedCount => _hintRevealedCount;

  int get starsPreview {
    if (movesUsed <= _effectiveStar3MaxMoves) return 3;
    if (movesUsed <= _effectiveStar2MaxMoves) return 2;
    return 1;
  }

  GameStatus get status {
    if (isGoalMet) return GameStatus.completed;
    if (_movesLeft <= 0) return GameStatus.failed;
    if (_isNoWayForward) return GameStatus.noWayForward;
    return GameStatus.playing;
  }

  bool get isGoalMet {
    return switch (level.goal) {
      ScoreGoal(:final target) => _score >= target,
      WordsGoal(:final count, :final minLength) =>
        _foundWords.where((w) => w.length >= minLength).length >= count,
      CombinedGoal(:final targetScore, :final wordCount) =>
        _score >= targetScore && _foundWords.length >= wordCount,
    };
  }

  void _initFresh([GeneratedBoard? preGenerated]) {
    final generated =
        preGenerated ?? BoardGenerator.generate(level, dictionary);
    _board = generated.board;
    _plantedSolution = generated.plantedSolution;
    _effectiveMaxMoves = generated.maxMoves;
    _effectiveStar3MaxMoves = generated.star3MaxMoves;
    _effectiveStar2MaxMoves = generated.star2MaxMoves;
    _score = 0;
    _movesLeft = _effectiveMaxMoves;
    _foundWords.clear();
    _bestWord = '';
    _bestWordScore = 0;
    _rng = SeededRandom(0)..state = generated.rngState;
    _nextTileId = generated.nextTileId;
    _hintsLeft = GameConfig.freeHintsPerLevel;
    _adRefillsUsed = 0;
    _shuffleAdRefillsUsed = 0;
    _paidHintsLeft = 0;
    _paidShufflesLeft = 0;
    _paidUndosLeft = 0;
    _paidRefunded = false;
    _shufflesLeft = GameConfig.shufflesPerLevel;
    _undosLeft = GameConfig.undosPerLevel;
    _undoStack.clear();
    _isNoWayForward = false;
  }

  GameSnapshot snapshot({bool includeUndoStack = true}) {
    return GameSnapshot(
      board: _board,
      score: _score,
      movesLeft: _movesLeft,
      foundWords: List<String>.from(_foundWords),
      bestWord: _bestWord,
      bestWordScore: _bestWordScore,
      rngState: _rng.state,
      nextTileId: _nextTileId,
      hintsLeft: _hintsLeft,
      adRefillsUsed: _adRefillsUsed,
      shuffleAdRefillsUsed: _shuffleAdRefillsUsed,
      paidHintsLeft: _paidHintsLeft,
      paidShufflesLeft: _paidShufflesLeft,
      paidUndosLeft: _paidUndosLeft,
      paidRefunded: _paidRefunded,
      shufflesLeft: _shufflesLeft,
      undosLeft: _undosLeft,
      plantedSolution: _plantedSolution,
      derivedMaxMoves: _effectiveMaxMoves,
      derivedStar3MaxMoves: _effectiveStar3MaxMoves,
      derivedStar2MaxMoves: _effectiveStar2MaxMoves,
      undoStack: includeUndoStack
          ? List<GameSnapshot>.unmodifiable(_undoStack)
          : const [],
    );
  }

  /// Deterministic submit pipeline: marks selected tiles as struck in-place
  /// without gravity or refill.
  SubmitResult submit(List<Position> path) {
    final word = SelectionLogic.wordFromPath(path, _board).toUpperCase();

    if (path.length < GameConfig.minWordLength) {
      return SubmitResult(
        status: SubmitStatus.tooShort,
        word: word,
        gameStatus: status,
      );
    }

    for (final p in path) {
      final t = _board.tileAt(p);
      if (t == null || t.struck || rules.isTileRestricted(t, _board)) {
        return SubmitResult(
          status: SubmitStatus.ruleViolation,
          word: word,
          gameStatus: status,
        );
      }
    }

    final violated = rules.firstViolatedRule(word);
    if (violated != null) {
      return SubmitResult(
        status: SubmitStatus.ruleViolation,
        word: word,
        gameStatus: status,
        violatedRuleId: violated.id,
        violatedRuleTitle: violated.title,
      );
    }

    if (!dictionary.contains(word)) {
      return SubmitResult(
        status: SubmitStatus.notAWord,
        word: word,
        gameStatus: status,
      );
    }

    if (_foundWords.contains(word)) {
      return SubmitResult(
        status: SubmitStatus.duplicate,
        word: word,
        gameStatus: status,
      );
    }

    // Valid word: push undo snapshot (capped at 3) before mutating.
    if (_undoStack.length >= 3) {
      _undoStack.removeAt(0);
    }
    _undoStack.add(snapshot(includeUndoStack: false));

    var usedSpecial = false;
    final nextCells = _board.toMutableCells();
    for (final p in path) {
      final t = nextCells[p.row][p.col];
      if (t != null) {
        if (t.special) usedSpecial = true;
        nextCells[p.row][p.col] = t.copyWith(struck: true);
      }
    }

    final wordScore = Scoring.scorePath(path, _board, rules: rules);
    _score += wordScore;
    _movesLeft = (_movesLeft - 1).clamp(0, _effectiveMaxMoves);
    _foundWords.add(word);
    if (wordScore > _bestWordScore) {
      _bestWord = word;
      _bestWordScore = wordScore;
    }

    _board = _board.copyWithCells(nextCells);
    _hintTarget = null;
    _hintRevealedCount = 0;

    _recomputeNoWayForward();

    return SubmitResult(
      status: SubmitStatus.valid,
      word: word,
      wordScore: wordScore,
      struckPositions: List<Position>.unmodifiable(path),
      gameStatus: status,
      usedSpecial: usedSpecial,
    );
  }

  void _recomputeNoWayForward() {
    if (isGoalMet || _movesLeft <= 0) {
      _isNoWayForward = false;
      return;
    }
    final reach = BoardSolver.checkGoalReachable(
      board: _board,
      rules: rules,
      dictionary: dictionary,
      goal: level.goal,
      currentScore: _score,
      foundWords: _foundWords,
      movesLeft: _movesLeft,
      plantedSolution: _plantedSolution,
    );
    _isNoWayForward = reach == ReachabilityResult.unreachable;
  }

  bool _matchesPrefix(List<Position> path, List<Position> targetPath) {
    if (path.length > targetPath.length) return false;
    for (var i = 0; i < path.length; i++) {
      if (path[i] != targetPath[i]) return false;
    }
    return true;
  }

  /// Clears the active hint target if the player's selection diverges from it.
  void onSelectionChanged(List<Position> currentPath) {
    final target = _hintTarget;
    if (target == null) return;
    if (!_matchesPrefix(currentPath, target.path)) {
      _hintTarget = null;
      _hintRevealedCount = 0;
    }
  }

  bool _isPlantedWordIntact(PlantedWord pw) {
    if (_foundWords.contains(pw.word)) return false;
    return pw.path.every((p) {
      final t = _board.tileAt(p);
      return t != null && !t.struck && !rules.isTileRestricted(t, _board);
    });
  }

  /// Reveals one additional tile of the planted target word (or solver fallback
  /// if the planted solution was damaged). Never auto-selects or submits.
  HintOutcome requestHint(List<Position> currentPath) {
    if (_hintsLeft <= 0 || status != GameStatus.playing) {
      return const HintOutcome(type: HintOutcomeType.noCharges);
    }

    var target = _hintTarget;
    if (target != null &&
        (!_matchesPrefix(currentPath, target.path) ||
            currentPath.length >= target.path.length)) {
      target = null;
      _hintTarget = null;
      _hintRevealedCount = 0;
    }

    if (target == null) {
      SolvedWord? picked;

      // 1. Prefer an intact planted word matching currentPath.
      for (final pw in _plantedSolution) {
        if (!_isPlantedWordIntact(pw)) continue;
        if (_matchesPrefix(currentPath, pw.path) &&
            currentPath.length < pw.path.length) {
          picked = SolvedWord(
            word: pw.word,
            path: pw.path,
            score: Scoring.scorePath(pw.path, _board, rules: rules),
          );
          break;
        }
      }

      // 2. Fallback to solver if planted words were damaged or don't match prefix.
      picked ??= BoardSolver.bestWordKeepingGoalReachable(
        board: _board,
        rules: rules,
        dictionary: dictionary,
        goal: level.goal,
        currentScore: _score,
        foundWords: _foundWords,
        movesLeft: _movesLeft,
        prefixPath: currentPath,
      );

      if (picked == null) {
        if (currentPath.isNotEmpty) {
          final validity = WordValidityEvaluator.evaluate(
            path: currentPath,
            board: _board,
            rules: rules,
            dictionary: dictionary,
            foundWords: _foundWords,
          );
          if (validity.status == WordValidityStatus.valid) {
            return const HintOutcome(
              type: HintOutcomeType.wordAlreadyComplete,
              message: 'Valid word ready! Tap Submit.',
            );
          }
          return HintOutcome(
            type: HintOutcomeType.deadEndBacktrack,
            revealedTiles: [currentPath.last],
            startOrder: currentPath.length,
            message:
                'Tap the first letter to clear or tap the last tile to undo.',
          );
        }
        return const HintOutcome(
          type: HintOutcomeType.noWordsAvailable,
          message: 'No words available',
        );
      }
      target = picked;
      _hintTarget = picked;
      _hintRevealedCount = currentPath.length;
    }

    if (_hintRevealedCount < currentPath.length) {
      _hintRevealedCount = currentPath.length;
    }

    if (_hintRevealedCount >= target.path.length) {
      return HintOutcome(
        type: HintOutcomeType.revealed,
        revealedTiles: List<Position>.unmodifiable(
          target.path.sublist(currentPath.length),
        ),
        startOrder: currentPath.length + 1,
      );
    }

    _hintRevealedCount++;
    _hintsLeft--;
    // Spend free and ad-earned charges first; paid charges are spent last.
    if (_paidHintsLeft > _hintsLeft) {
      _paidHintsLeft = _hintsLeft;
    }
    return HintOutcome(
      type: HintOutcomeType.revealed,
      revealedTiles: List<Position>.unmodifiable(
        target.path.sublist(currentPath.length, _hintRevealedCount),
      ),
      startOrder: currentPath.length + 1,
      consumedCharge: true,
    );
  }

  /// Grants [GameConfig.hintsPerRewardedAd] hint charges after a completed
  /// rewarded ad, respecting [GameConfig.maxAdRefillsPerLevel].
  bool grantAdHintRefill() {
    if (status != GameStatus.playing ||
        _adRefillsUsed >= GameConfig.maxAdRefillsPerLevel) {
      return false;
    }
    _hintsLeft += GameConfig.hintsPerRewardedAd;
    _adRefillsUsed++;
    return true;
  }

  /// Grants [count] hint charges purchased with coins or from Store inventory.
  /// Tracked separately so unused paid charges can be refunded exactly once.
  bool grantPurchasedHints(int count) {
    if (count <= 0 || status != GameStatus.playing) return false;
    _hintsLeft += count;
    _paidHintsLeft += count;
    _paidRefunded = false;
    return true;
  }

  /// Grants [count] undo charges purchased with coins or from Store inventory.
  /// Allowed both during playing and from [GameStatus.noWayForward].
  bool grantPurchasedUndos(int count) {
    if (count <= 0 ||
        (status != GameStatus.playing && status != GameStatus.noWayForward)) {
      return false;
    }
    _undosLeft += count;
    _paidUndosLeft += count;
    _paidRefunded = false;
    return true;
  }

  /// Grants [count] shuffle charges (via coin purchase, Store inventory, or ad).
  bool grantShuffleRefill(int count, {bool countAsAdRefill = false}) {
    if (count <= 0 || status != GameStatus.playing) return false;
    if (countAsAdRefill &&
        _shuffleAdRefillsUsed >= GameConfig.maxShuffleAdRefillsPerLevel) {
      return false;
    }
    _shufflesLeft += count;
    if (countAsAdRefill) {
      _shuffleAdRefillsUsed++;
    } else {
      _paidShufflesLeft += count;
      _paidRefunded = false;
    }
    return true;
  }

  /// Returns unused paid power-ups without mutating engine state, so callers
  /// can persist the Store credit first and commit via [claimUnusedPaidPowerUps].
  ({int hints, int shuffles, int undos}) peekUnusedPaidPowerUps() {
    if (_paidRefunded) {
      return (hints: 0, shuffles: 0, undos: 0);
    }
    return (
      hints: _paidHintsLeft.clamp(0, _hintsLeft),
      shuffles: _paidShufflesLeft.clamp(0, _shufflesLeft),
      undos: _paidUndosLeft.clamp(0, _undosLeft),
    );
  }

  /// Claims and zeroes out any unused paid hints, shuffles, and undos so they
  /// can be returned to the player's Store bag **exactly once**.
  ({int hints, int shuffles, int undos}) claimUnusedPaidPowerUps() {
    if (_paidRefunded) {
      return (hints: 0, shuffles: 0, undos: 0);
    }
    final hints = _paidHintsLeft.clamp(0, _hintsLeft);
    final shuffles = _paidShufflesLeft.clamp(0, _shufflesLeft);
    final undos = _paidUndosLeft.clamp(0, _undosLeft);
    _hintsLeft -= hints;
    _shufflesLeft -= shuffles;
    _undosLeft -= undos;
    _paidHintsLeft = 0;
    _paidShufflesLeft = 0;
    _paidUndosLeft = 0;
    _paidRefunded = true;
    return (hints: hints, shuffles: shuffles, undos: undos);
  }

  /// Rearranges only unstruck tiles; struck tiles never move or change.
  ShuffleResult shuffle() {
    if (_shufflesLeft <= 0 || status != GameStatus.playing) {
      return const ShuffleResult(success: false);
    }

    final remainingPlanted = _plantedSolution
        .where((pw) => !_foundWords.contains(pw.word))
        .toList();

    // 1. Try re-planting remaining required words in the free cells.
    if (remainingPlanted.isNotEmpty) {
      final replanted = BoardGenerator.replantUnstruck(
        board: _board,
        remainingWords: remainingPlanted,
        rules: rules,
        generator: _generator,
        rng: _rng,
      );
      if (replanted != null) {
        // Re-locate planted paths on the replanted board.
        final newPlanted = <PlantedWord>[];
        final found = BoardSolver.findAll(
          replanted,
          rules,
          dictionary,
          excludedWords: _foundWords.toSet(),
        );
        final byWord = {for (final sw in found) sw.word: sw.path};
        for (final pw in remainingPlanted) {
          final p = byWord[pw.word];
          if (p != null) {
            newPlanted.add(PlantedWord(word: pw.word, path: p));
          }
        }
        final reach = BoardSolver.checkGoalReachable(
          board: replanted,
          rules: rules,
          dictionary: dictionary,
          goal: level.goal,
          currentScore: _score,
          foundWords: _foundWords,
          movesLeft: _movesLeft,
          plantedSolution: newPlanted,
        );
        if (reach != ReachabilityResult.unreachable) {
          _board = replanted;
          if (newPlanted.isNotEmpty) _plantedSolution = newPlanted;
          _shufflesLeft--;
          if (_paidShufflesLeft > _shufflesLeft) {
            _paidShufflesLeft = _shufflesLeft;
          }
          _hintTarget = null;
          _hintRevealedCount = 0;
          return const ShuffleResult(success: true);
        }
      }
    }

    // 2. Fallback: permute only the unstruck tiles until solver confirms reachable.
    final freePositions = <Position>[];
    final freeTiles = <Tile>[];
    for (var r = 0; r < _board.rows; r++) {
      for (var c = 0; c < _board.cols; c++) {
        final t = _board.cells[r][c];
        if (t != null && !t.struck) {
          freePositions.add(Position(r, c));
          freeTiles.add(t);
        }
      }
    }

    if (freeTiles.length >= 2) {
      for (var attempt = 0; attempt < 20; attempt++) {
        final shuffled = List<Tile>.from(freeTiles);
        for (var i = shuffled.length - 1; i > 0; i--) {
          final j = _rng.nextInt(i + 1);
          final tmp = shuffled[i];
          shuffled[i] = shuffled[j];
          shuffled[j] = tmp;
        }
        final cells = _board.toMutableCells();
        for (var i = 0; i < freePositions.length; i++) {
          final p = freePositions[i];
          cells[p.row][p.col] = shuffled[i];
        }
        final candidateBoard = _board.copyWithCells(cells);
        final reach = BoardSolver.checkGoalReachable(
          board: candidateBoard,
          rules: rules,
          dictionary: dictionary,
          goal: level.goal,
          currentScore: _score,
          foundWords: _foundWords,
          movesLeft: _movesLeft,
        );
        if (reach != ReachabilityResult.unreachable) {
          _board = candidateBoard;
          _shufflesLeft--;
          if (_paidShufflesLeft > _shufflesLeft) {
            _paidShufflesLeft = _shufflesLeft;
          }
          _hintTarget = null;
          _hintRevealedCount = 0;
          return const ShuffleResult(success: true);
        }
      }
    }

    return const ShuffleResult(
      success: false,
      message: 'Cannot shuffle remaining tiles safely.',
    );
  }

  /// Restores the last snapshot (board with unstruck tiles, score, moves, foundWords).
  /// Allowed both during playing and from [GameStatus.noWayForward].
  bool undo() {
    if (!canUndo ||
        (status != GameStatus.playing && status != GameStatus.noWayForward)) {
      return false;
    }
    final prev = _undoStack.removeLast();
    _board = prev.board;
    _score = prev.score;
    _movesLeft = prev.movesLeft;
    _foundWords
      ..clear()
      ..addAll(prev.foundWords);
    _bestWord = prev.bestWord;
    _bestWordScore = prev.bestWordScore;
    _rng = SeededRandom(0)..state = prev.rngState;
    _nextTileId = prev.nextTileId;
    if (prev.plantedSolution.isNotEmpty) {
      _plantedSolution = prev.plantedSolution;
    }
    _undosLeft--;
    if (_paidUndosLeft > _undosLeft) {
      _paidUndosLeft = _undosLeft;
    }
    _hintTarget = null;
    _hintRevealedCount = 0;
    _isNoWayForward = false;
    return true;
  }

  void restart([GeneratedBoard? preGenerated]) {
    _hintTarget = null;
    _hintRevealedCount = 0;
    _initFresh(preGenerated);
  }
}
