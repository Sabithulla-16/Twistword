import '../../../core/utils/seeded_random.dart';
import '../models/models.dart';
import 'board_generator.dart';
import 'board_physics.dart';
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

/// Pure-Dart authoritative game engine for a single TwistWord level.
class GameEngine {
  GameEngine({
    required this.level,
    required this.dictionary,
    GameSnapshot? resumeSnapshot,
    Board? initialBoardOverride,
  }) : rules = RuleSet(RuleRegistry.fromSpecs(level.rules)),
       _generator = LetterGenerator(
         rules: RuleSet(RuleRegistry.fromSpecs(level.rules)),
         allowSpecials: level.chapter >= 2,
       ) {
    if (resumeSnapshot != null) {
      _board = resumeSnapshot.board;
      _score = resumeSnapshot.score;
      _movesLeft = resumeSnapshot.movesLeft;
      _foundWords.addAll(resumeSnapshot.foundWords);
      _bestWord = resumeSnapshot.bestWord;
      _bestWordScore = resumeSnapshot.bestWordScore;
      _rng = SeededRandom(0)..state = resumeSnapshot.rngState;
      _nextTileId = resumeSnapshot.nextTileId;
      _hintsLeft = resumeSnapshot.hintsLeft;
      _shufflesLeft = resumeSnapshot.shufflesLeft;
      _undosLeft = resumeSnapshot.undosLeft;
      _undoStack
        ..clear()
        ..addAll(resumeSnapshot.undoStack.take(3));
    } else if (initialBoardOverride != null) {
      _board = initialBoardOverride;
      _score = 0;
      _movesLeft = level.maxMoves;
      _bestWord = '';
      _bestWordScore = 0;
      _rng = SeededRandom(level.seed);
      _nextTileId = initialBoardOverride.rows * initialBoardOverride.cols + 1;
      _hintsLeft = GameConfig.hintsPerLevel;
      _shufflesLeft = GameConfig.shufflesPerLevel;
      _undosLeft = GameConfig.undosPerLevel;
    } else {
      _initFresh();
    }
  }

  final LevelDef level;
  final Dictionary dictionary;
  final RuleSet rules;
  final LetterGenerator _generator;

  late Board _board;
  late int _score;
  late int _movesLeft;
  final List<String> _foundWords = [];
  late String _bestWord;
  late int _bestWordScore;
  late SeededRandom _rng;
  late int _nextTileId;
  late int _hintsLeft;
  late int _shufflesLeft;
  late int _undosLeft;
  final List<GameSnapshot> _undoStack = [];
  SolvedWord? _hintTarget;
  int _hintRevealedCount = 0;

  Board get board => _board;
  int get score => _score;
  int get movesLeft => _movesLeft;
  int get movesUsed => level.maxMoves - _movesLeft;
  List<String> get foundWords => List.unmodifiable(_foundWords);
  String get bestWord => _bestWord;
  int get bestWordScore => _bestWordScore;
  int get hintsLeft => _hintsLeft;
  int get shufflesLeft => _shufflesLeft;
  int get undosLeft => _undosLeft;
  bool get canUndo => _undosLeft > 0 && _undoStack.isNotEmpty;
  SolvedWord? get hintTarget => _hintTarget;
  int get hintRevealedCount => _hintRevealedCount;

  int get starsPreview => level.starsForMovesUsed(movesUsed);

  GameStatus get status {
    if (isGoalMet) return GameStatus.completed;
    if (_movesLeft <= 0) return GameStatus.failed;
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

  void _initFresh() {
    final generated = BoardGenerator.generate(level, dictionary);
    _board = generated.board;
    _score = 0;
    _movesLeft = level.maxMoves;
    _foundWords.clear();
    _bestWord = '';
    _bestWordScore = 0;
    _rng = SeededRandom(0)..state = generated.rngState;
    _nextTileId = generated.nextTileId;
    _hintsLeft = GameConfig.hintsPerLevel;
    _shufflesLeft = GameConfig.shufflesPerLevel;
    _undosLeft = GameConfig.undosPerLevel;
    _undoStack.clear();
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
      shufflesLeft: _shufflesLeft,
      undosLeft: _undosLeft,
      undoStack: includeUndoStack
          ? List<GameSnapshot>.unmodifiable(_undoStack)
          : const [],
    );
  }

  /// Deterministic submit pipeline per GAME_LOGIC_SPEC §7.
  SubmitResult submit(List<Position> path) {
    final word = SelectionLogic.wordFromPath(path, _board).toUpperCase();

    if (path.length < GameConfig.minWordLength) {
      return SubmitResult(
        status: SubmitStatus.tooShort,
        word: word,
        gameStatus: status,
      );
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
    for (final p in path) {
      if (_board.tileAt(p)?.special == true) {
        usedSpecial = true;
        break;
      }
    }

    final wordScore = Scoring.scorePath(path, _board, rules: rules);
    _score += wordScore;
    _movesLeft = (_movesLeft - 1).clamp(0, level.maxMoves);
    _foundWords.add(word);
    if (wordScore > _bestWordScore) {
      _bestWord = word;
      _bestWordScore = wordScore;
    }

    final physics = BoardPhysics.clearGravityAndRefill(
      board: _board,
      clearedPositions: path,
      generator: _generator,
      rng: _rng,
      nextTileId: _nextTileId,
      rules: rules,
      dictionary: dictionary,
      excludedWords: _foundWords.toSet(),
    );

    _board = physics.board;
    _nextTileId = physics.nextTileId;
    _hintTarget = null;
    _hintRevealedCount = 0;

    return SubmitResult(
      status: SubmitStatus.valid,
      word: word,
      wordScore: wordScore,
      clearedPositions: List<Position>.unmodifiable(path),
      gravityMoves: physics.gravityMoves,
      spawns: physics.spawns,
      gameStatus: status,
      reshuffled: physics.reshuffled,
      usedSpecial: usedSpecial,
    );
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

  /// Reveals one additional tile of the target word, or gives a backtrack cue
  /// if [currentPath] is a dead end. Never mutates selection or moves.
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
      final picked = BoardSolver.bestWordFromPrefix(
        _board,
        rules,
        dictionary,
        currentPath,
        excludedWords: _foundWords.toSet(),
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
                "This path can't become a word. Tap the last tile to undo.",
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
    return HintOutcome(
      type: HintOutcomeType.revealed,
      revealedTiles: List<Position>.unmodifiable(
        target.path.sublist(currentPath.length, _hintRevealedCount),
      ),
      startOrder: currentPath.length + 1,
      consumedCharge: true,
    );
  }

  /// Legacy single-step helper kept for compatibility; prefers [requestHint].
  SolvedWord? hint() {
    if (_hintsLeft <= 0 || status != GameStatus.playing) return null;
    final best = BoardSolver.bestWord(
      _board,
      rules,
      dictionary,
      excludedWords: _foundWords.toSet(),
    );
    if (best != null) {
      _hintsLeft--;
    }
    return best;
  }

  /// Shuffles existing tiles randomly without consuming a move.
  bool shuffle() {
    if (_shufflesLeft <= 0 || status != GameStatus.playing) return false;
    _board = BoardPhysics.shuffleBoard(
      _board,
      _rng,
      rules,
      dictionary,
      excludedWords: _foundWords.toSet(),
    );
    _shufflesLeft--;
    _hintTarget = null;
    _hintRevealedCount = 0;
    return true;
  }

  /// Restores the last snapshot (board, score, moves, foundWords, RNG, tileId).
  /// Helper counters (hints/shuffles) are preserved; undo itself consumes 1 undo.
  bool undo() {
    if (!canUndo || status != GameStatus.playing) return false;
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
    _undosLeft--;
    _hintTarget = null;
    _hintRevealedCount = 0;
    return true;
  }

  void restart() {
    _hintTarget = null;
    _hintRevealedCount = 0;
    _initFresh();
  }
}
