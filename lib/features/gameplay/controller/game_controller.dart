import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ads/hint_ad_controller.dart';
import '../../../core/audio/audio_service.dart';
import '../../../core/audio/tts_service.dart';
import '../../../core/dictionary/definition_repository.dart';
import '../../../core/haptics/haptics_service.dart';
import '../../../core/storage/daily_repository.dart';
import '../../../core/storage/game_save_repository.dart';
import '../../../core/storage/storage_models.dart';
import '../../../core/storage/storage_providers.dart';
import '../../../core/theme/app_motion.dart';
import '../../daily/daily_notifier.dart';
import '../../daily/daily_puzzle_generator.dart';
import '../../home/progress_notifier.dart';
import '../../settings/settings_notifier.dart';
import '../engine/board_generator.dart';
import '../engine/dictionary.dart';
import '../engine/game_engine.dart';
import '../engine/rules.dart';
import '../engine/selection_logic.dart';
import '../engine/word_validity.dart';
import '../models/models.dart';
import 'game_assets.dart';

part 'game_powerups.dart';
part 'game_persistence.dart';

enum ControllerPhase {
  idle,
  loading,
  playing,
  animating,
  paused,
  noWayForward,
  completed,
  failed,
}

class GameUiState extends Equatable {
  const GameUiState({
    this.phase = ControllerPhase.idle,
    this.level,
    this.board,
    this.rules = const RuleSet([]),
    this.selectedPath = const [],
    this.hintPath = const [],
    this.hintStartOrder = 1,
    this.score = 0,
    this.movesLeft = 0,
    this.maxMoves = 0,
    this.star3MaxMoves = 0,
    this.star2MaxMoves = 0,
    this.foundWords = const [],
    this.bestWord = '',
    this.bestWordScore = 0,
    this.starsPreview = 3,
    this.hintsLeft = GameConfig.freeHintsPerLevel,
    this.shufflesLeft = GameConfig.shufflesPerLevel,
    this.undosLeft = GameConfig.undosPerLevel,
    this.canUndo = false,
    this.hasUndoMove = false,
    this.lastResult,
    this.feedbackMessage,
    this.definitionToast,
    this.activeDefinition,
    this.isCurrentWordValid = false,
    this.validityStatus = WordValidityStatus.empty,
    this.violatedRuleTitle,
    this.potentialScore = 0,
    this.coinsAwarded = 0,
    this.isDaily = false,
    this.dailyDateKey,
  });

  final ControllerPhase phase;
  final LevelDef? level;
  final Board? board;
  final RuleSet rules;
  final List<Position> selectedPath;
  final List<Position> hintPath;
  final int hintStartOrder;
  final int score;
  final int movesLeft;
  final int maxMoves;
  final int star3MaxMoves;
  final int star2MaxMoves;
  int get movesUsed => maxMoves - movesLeft;
  final List<String> foundWords;
  final String bestWord;
  final int bestWordScore;
  final int starsPreview;
  final int hintsLeft;
  final int shufflesLeft;
  final int undosLeft;
  final bool canUndo;
  final bool hasUndoMove;
  final SubmitResult? lastResult;
  final String? feedbackMessage;
  final String? definitionToast;
  final WordDefinition? activeDefinition;
  final bool isCurrentWordValid;
  final WordValidityStatus validityStatus;
  final String? violatedRuleTitle;
  final int potentialScore;
  final int coinsAwarded;
  final bool isDaily;
  final String? dailyDateKey;

  GameMode get mode => isDaily ? GameMode.daily : GameMode.level;

  String get currentWord {
    final b = board;
    if (b == null || selectedPath.isEmpty) return '';
    return SelectionLogic.wordFromPath(selectedPath, b);
  }

  GameUiState copyWith({
    ControllerPhase? phase,
    LevelDef? level,
    Board? board,
    RuleSet? rules,
    List<Position>? selectedPath,
    List<Position>? hintPath,
    int? hintStartOrder,
    int? score,
    int? movesLeft,
    int? maxMoves,
    int? star3MaxMoves,
    int? star2MaxMoves,
    List<String>? foundWords,
    String? bestWord,
    int? bestWordScore,
    int? starsPreview,
    int? hintsLeft,
    int? shufflesLeft,
    int? undosLeft,
    bool? canUndo,
    bool? hasUndoMove,
    SubmitResult? lastResult,
    bool clearLastResult = false,
    String? feedbackMessage,
    bool clearFeedback = false,
    String? definitionToast,
    bool clearDefinition = false,
    WordDefinition? activeDefinition,
    bool? isCurrentWordValid,
    WordValidityStatus? validityStatus,
    String? violatedRuleTitle,
    bool clearViolatedRule = false,
    int? potentialScore,
    int? coinsAwarded,
    bool? isDaily,
    String? dailyDateKey,
  }) {
    return GameUiState(
      phase: phase ?? this.phase,
      level: level ?? this.level,
      board: board ?? this.board,
      rules: rules ?? this.rules,
      selectedPath: selectedPath ?? this.selectedPath,
      hintPath: hintPath ?? this.hintPath,
      hintStartOrder: hintStartOrder ?? this.hintStartOrder,
      score: score ?? this.score,
      movesLeft: movesLeft ?? this.movesLeft,
      maxMoves: maxMoves ?? this.maxMoves,
      star3MaxMoves: star3MaxMoves ?? this.star3MaxMoves,
      star2MaxMoves: star2MaxMoves ?? this.star2MaxMoves,
      foundWords: foundWords ?? this.foundWords,
      bestWord: bestWord ?? this.bestWord,
      bestWordScore: bestWordScore ?? this.bestWordScore,
      starsPreview: starsPreview ?? this.starsPreview,
      hintsLeft: hintsLeft ?? this.hintsLeft,
      shufflesLeft: shufflesLeft ?? this.shufflesLeft,
      undosLeft: undosLeft ?? this.undosLeft,
      canUndo: canUndo ?? this.canUndo,
      hasUndoMove: hasUndoMove ?? this.hasUndoMove,
      lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      definitionToast: clearDefinition
          ? null
          : (definitionToast ?? this.definitionToast),
      activeDefinition: clearDefinition
          ? null
          : (activeDefinition ?? this.activeDefinition),
      isCurrentWordValid: isCurrentWordValid ?? this.isCurrentWordValid,
      validityStatus: validityStatus ?? this.validityStatus,
      violatedRuleTitle: clearViolatedRule
          ? null
          : (violatedRuleTitle ?? this.violatedRuleTitle),
      potentialScore: potentialScore ?? this.potentialScore,
      coinsAwarded: coinsAwarded ?? this.coinsAwarded,
      isDaily: isDaily ?? this.isDaily,
      dailyDateKey: dailyDateKey ?? this.dailyDateKey,
    );
  }

  @override
  List<Object?> get props => [
    phase,
    level,
    board,
    selectedPath,
    hintPath,
    hintStartOrder,
    score,
    movesLeft,
    maxMoves,
    star3MaxMoves,
    star2MaxMoves,
    foundWords,
    bestWord,
    bestWordScore,
    starsPreview,
    hintsLeft,
    shufflesLeft,
    undosLeft,
    canUndo,
    hasUndoMove,
    lastResult,
    feedbackMessage,
    definitionToast,
    activeDefinition,
    isCurrentWordValid,
    validityStatus,
    violatedRuleTitle,
    potentialScore,
    coinsAwarded,
    isDaily,
    dailyDateKey,
  ];
}

class GameController extends Notifier<GameUiState> {
  GameEngine? _engine;
  Dictionary? _dictionary;
  Future<void> Function(Duration)? _delayOverride;
  Timer? _definitionTimer;
  Future<void>? _refundInFlight;
  GameEngine? _refundInFlightEngine;

  @override
  GameUiState build() {
    ref.onDispose(() => _definitionTimer?.cancel());
    return const GameUiState();
  }

  /// Allows tests to inject a fast/zero delay for animation locking.
  void setDelayOverride(Future<void> Function(Duration)? fn) {
    _delayOverride = fn;
  }

  Future<void> _wait(Duration d) async {
    final override = _delayOverride;
    if (override != null) {
      await override(d);
    } else {
      await Future<void>.delayed(d);
    }
  }

  GameUiState get _state => state;
  set _state(GameUiState next) => state = next;

  GameSaveRepository get _saveRepo => ref.read(gameSaveRepositoryProvider);
  DailyRepository get _dailyRepo => ref.read(dailyRepositoryProvider);
  AudioService get _audio => ref.read(audioServiceProvider);
  TtsService get _tts => ref.read(ttsServiceProvider);
  HapticsService get _haptics => ref.read(hapticsServiceProvider);

  Future<void> startLevel(
    int levelId, {
    bool resumeIfSaved = true,
    bool autoHint = false,
  }) async {
    final assets = ref.read(gameAssetsProvider);
    if (assets == null) return;

    state = state.copyWith(phase: ControllerPhase.loading);
    _dictionary = assets.dictionary;
    final level = assets.levelById(levelId);

    final resumeSnap = resumeIfSaved ? _loadLevelResumeSnapshot(levelId) : null;

    final GeneratedBoard? generated = resumeSnap == null
        ? await BoardGenerator.generateAsync(level, assets.dictionary)
        : null;

    _engine = GameEngine(
      level: level,
      dictionary: assets.dictionary,
      resumeSnapshot: resumeSnap,
      generatedBoardOverride: generated,
    );

    final isResumed = resumeSnap != null;
    final storedUndos = ref.read(progressNotifierProvider).storedUndos;
    final canRecoverDeadEnd =
        _engine!.canUndo || (_engine!.hasUndoMove && storedUndos > 0);
    final initialPhase = isResumed
        ? ControllerPhase.paused
        : (_engine!.status == GameStatus.noWayForward
              ? (canRecoverDeadEnd
                    ? ControllerPhase.noWayForward
                    : ControllerPhase.failed)
              : ControllerPhase.playing);
    _syncFromEngine(
      phase: initialPhase,
      isDaily: false,
      clearLastResult: true,
      clearFeedback: true,
      clearDefinition: true,
    );
    if (isResumed) {
      _audio.setMusicDucked(true);
    }

    if (autoHint && !isResumed && initialPhase == ControllerPhase.playing) {
      hint();
    }
  }

  Future<void> startDaily(String dateKey, {bool resumeIfSaved = true}) async {
    final assets = ref.read(gameAssetsProvider);
    if (assets == null) return;

    state = state.copyWith(
      phase: ControllerPhase.loading,
      isDaily: true,
      dailyDateKey: dateKey,
    );
    _dictionary = assets.dictionary;
    final level = DailyPuzzleGenerator.levelForDate(dateKey, assets.dictionary);

    final resumeSnap = resumeIfSaved ? _loadDailyResumeSnapshot(dateKey) : null;

    final GeneratedBoard? generated = resumeSnap == null
        ? await BoardGenerator.generateAsync(level, assets.dictionary)
        : null;

    _engine = GameEngine(
      level: level,
      dictionary: assets.dictionary,
      resumeSnapshot: resumeSnap,
      generatedBoardOverride: generated,
    );

    final isResumed = resumeSnap != null;
    final storedUndos = ref.read(progressNotifierProvider).storedUndos;
    final canRecoverDeadEnd =
        _engine!.canUndo || (_engine!.hasUndoMove && storedUndos > 0);
    final initialPhase = isResumed
        ? ControllerPhase.paused
        : (_engine!.status == GameStatus.noWayForward
              ? (canRecoverDeadEnd
                    ? ControllerPhase.noWayForward
                    : ControllerPhase.failed)
              : ControllerPhase.playing);
    _syncFromEngine(
      phase: initialPhase,
      isDaily: true,
      dailyDateKey: dateKey,
      clearLastResult: true,
      clearFeedback: true,
      clearDefinition: true,
    );
    if (isResumed) {
      _audio.setMusicDucked(true);
    }
  }

  void selectTile(Position pos) {
    final engine = _engine;
    if (engine == null || state.phase != ControllerPhase.playing) return;

    final step = SelectionLogic.tapTile(
      state.selectedPath,
      pos,
      engine.board,
      engine.rules,
    );
    _handleSelectionStep(step);
  }

  void dragEnter(Position pos) {
    final engine = _engine;
    if (engine == null || state.phase != ControllerPhase.playing) return;

    final step = SelectionLogic.dragEnter(
      state.selectedPath,
      pos,
      engine.board,
      engine.rules,
    );
    _handleSelectionStep(step);
  }

  void _handleSelectionStep(SelectionStepResult step) {
    switch (step.action) {
      case SelectionAction.added:
        _audio.playSfx(SoundEffect.select);
        _haptics.selection();
        _updatePath(step.path);
      case SelectionAction.backtracked:
        _audio.playSfx(SoundEffect.tap);
        _haptics.selection();
        _updatePath(step.path);
      case SelectionAction.cleared:
        _audio.playSfx(SoundEffect.tap);
        _haptics.light();
        _updatePath(step.path);
      case SelectionAction.ignoredNonAdjacent:
      case SelectionAction.ignoredRestricted:
      case SelectionAction.ignoredRuleBlocked:
      case SelectionAction.ignoredAlreadySelected:
        _haptics.light();
      case SelectionAction.ignoredMaxLength:
      case SelectionAction.ignoredSameTile:
        break;
    }
  }

  void clearSelection() {
    if (state.phase != ControllerPhase.playing) return;
    _updatePath(const []);
  }

  void _updatePath(List<Position> path) {
    final engine = _engine;
    final dict = _dictionary;
    if (engine == null || dict == null) return;

    engine.onSelectionChanged(path);
    final result = WordValidityEvaluator.evaluate(
      path: path,
      board: engine.board,
      rules: engine.rules,
      dictionary: dict,
      foundWords: engine.foundWords,
    );

    if (result.status != state.validityStatus && path.isNotEmpty) {
      _haptics.light();
      if (result.status == WordValidityStatus.valid) {
        _audio.playSfx(SoundEffect.tap);
      }
    }

    if (path.isNotEmpty && state.activeDefinition != null) {
      _definitionTimer?.cancel();
    }

    state = state.copyWith(
      selectedPath: List.unmodifiable(path),
      hintPath: const [],
      isCurrentWordValid: result.isSubmitEnabled,
      validityStatus: result.status,
      violatedRuleTitle: result.violatedRuleTitle,
      clearViolatedRule: result.violatedRuleTitle == null,
      potentialScore: result.potentialScore,
      clearFeedback: true,
      clearDefinition: path.isNotEmpty,
    );
  }

  void dismissDefinition() {
    _definitionTimer?.cancel();
    if (state.activeDefinition == null && state.definitionToast == null) return;
    state = state.copyWith(clearDefinition: true);
  }

  Future<void> submit() async {
    final engine = _engine;
    if (engine == null || state.phase != ControllerPhase.playing) return;
    if (state.selectedPath.isEmpty) return;

    final result = engine.submit(state.selectedPath);

    if (!result.isValid) {
      _audio.playSfx(SoundEffect.invalid);
      _haptics.medium();
      final msg = switch (result.status) {
        SubmitStatus.tooShort => 'Too short (min 3 letters)',
        SubmitStatus.ruleViolation =>
          'Breaks rule: ${result.violatedRuleTitle ?? 'Twist'}',
        SubmitStatus.notAWord => 'Not a word',
        SubmitStatus.duplicate => 'Already found',
        SubmitStatus.valid => null,
      };
      state = state.copyWith(
        lastResult: result,
        feedbackMessage: msg,
        selectedPath: const [],
        isCurrentWordValid: false,
        validityStatus: WordValidityStatus.empty,
        clearViolatedRule: true,
        potentialScore: 0,
      );
      return;
    }

    // Valid word: animate strike-through in-place (no gravity or refill)
    _audio.playSfx(SoundEffect.valid);
    _haptics.light();

    _definitionTimer?.cancel();
    WordDefinition? activeDef;
    String? defToast;
    if (ref.read(settingsNotifierProvider).showDefinitions) {
      final repo = ref.read(definitionRepositoryProvider);
      if (repo.isLoaded) {
        activeDef = repo.lookup(result.word);
      } else {
        final legacy = _dictionary?.definitionOf(result.word);
        if (legacy != null && legacy.isNotEmpty) {
          activeDef = WordDefinition(
            word: result.word.toUpperCase(),
            pos: 'word',
            meaning: legacy,
          );
        }
      }
      if (activeDef != null) {
        defToast = '${activeDef.word}: ${activeDef.meaning}';
        _definitionTimer = Timer(const Duration(seconds: 8), () {
          if (state.activeDefinition?.word == activeDef?.word) {
            dismissDefinition();
          }
        });
      }
    }

    state = state.copyWith(
      phase: ControllerPhase.animating,
      board: engine.board,
      score: engine.score,
      movesLeft: engine.movesLeft,
      maxMoves: engine.effectiveMaxMoves,
      star3MaxMoves: engine.effectiveStar3MaxMoves,
      star2MaxMoves: engine.effectiveStar2MaxMoves,
      foundWords: engine.foundWords,
      bestWord: engine.bestWord,
      bestWordScore: engine.bestWordScore,
      starsPreview: engine.starsPreview,
      canUndo: engine.canUndo,
      hasUndoMove: engine.hasUndoMove,
      selectedPath: const [],
      hintPath: const [],
      isCurrentWordValid: false,
      validityStatus: WordValidityStatus.empty,
      clearViolatedRule: true,
      potentialScore: 0,
      lastResult: result,
      feedbackMessage: '+${result.wordScore}',
      definitionToast: defToast,
      activeDefinition: activeDef,
      clearDefinition: activeDef == null,
    );

    await _wait(AppMotion.normal);

    // Guard against dispose/abandon during animation
    if (_engine != engine || state.phase != ControllerPhase.animating) return;

    // Record every valid word (including the last word of a level/daily).
    await ref
        .read(progressNotifierProvider.notifier)
        .recordWordFound(
          word: result.word,
          score: result.wordScore,
          levelId: engine.level.id,
        );

    // Re-check active game after awaiting persistence so a stale submission
    // cannot refund, clear saves, or mutate phase for a newer game.
    if (_engine != engine || state.phase != ControllerPhase.animating) return;

    final storedUndos = ref.read(progressNotifierProvider).storedUndos;
    final canRecoverDeadEnd =
        engine.canUndo || (engine.hasUndoMove && storedUndos > 0);

    if (result.gameStatus == GameStatus.completed) {
      await _tts.stop();
      await refundUnusedPaidPowerUps();
      await _clearActiveSave();
      _audio.playSfx(SoundEffect.levelComplete);
      state = state.copyWith(phase: ControllerPhase.completed);
    } else if (result.gameStatus == GameStatus.failed ||
        (result.gameStatus == GameStatus.noWayForward && !canRecoverDeadEnd)) {
      await _tts.stop();
      await refundUnusedPaidPowerUps();
      await _clearActiveSave();
      _audio.playSfx(SoundEffect.levelFail);
      state = state.copyWith(phase: ControllerPhase.failed);
    } else if (result.gameStatus == GameStatus.noWayForward) {
      await _tts.stop();
      await saveSnapshotNow();
      _audio.playSfx(SoundEffect.invalid);
      state = state.copyWith(phase: ControllerPhase.noWayForward);
    } else {
      await saveSnapshotNow();
      if (ref.read(settingsNotifierProvider).readWordsAloud) {
        unawaited(
          _tts.speakWordAndMeaning(result.word, meaning: activeDef?.meaning),
        );
      }
      state = state.copyWith(phase: ControllerPhase.playing);
    }
  }

  Future<void> restart() async {
    final engine = _engine;
    if (engine == null) return;
    _definitionTimer?.cancel();
    await _tts.stop();
    await refundUnusedPaidPowerUps();
    final dict = _dictionary;
    final generated = dict != null
        ? await BoardGenerator.generateAsync(engine.level, dict)
        : null;
    engine.restart(generated);
    await _clearActiveSave();
    _syncFromEngine(
      phase: ControllerPhase.playing,
      clearLastResult: true,
      clearFeedback: true,
      clearDefinition: true,
    );
  }

  void pause() {
    if (state.phase == ControllerPhase.playing) {
      _definitionTimer?.cancel();
      unawaited(_tts.stop());
      saveSnapshotNow();
      _audio.setMusicDucked(true);
      state = state.copyWith(phase: ControllerPhase.paused);
    }
  }

  void resume() {
    if (state.phase == ControllerPhase.paused) {
      _audio.setMusicDucked(false);
      state = state.copyWith(phase: ControllerPhase.playing);
    }
  }

  Future<void> abandonGame() async {
    await refundUnusedPaidPowerUps();
    await _clearActiveSave();
    _audio.setMusicDucked(false);
    _engine = null;
    state = const GameUiState();
  }

  void _syncFromEngine({
    required ControllerPhase phase,
    bool? isDaily,
    String? dailyDateKey,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool clearLastResult = false,
    bool clearDefinition = false,
  }) {
    final engine = _engine!;
    state = state.copyWith(
      phase: phase,
      isDaily: isDaily,
      dailyDateKey: dailyDateKey,
      level: engine.level,
      board: engine.board,
      rules: engine.rules,
      selectedPath: const [],
      hintPath: const [],
      score: engine.score,
      movesLeft: engine.movesLeft,
      maxMoves: engine.effectiveMaxMoves,
      star3MaxMoves: engine.effectiveStar3MaxMoves,
      star2MaxMoves: engine.effectiveStar2MaxMoves,
      foundWords: engine.foundWords,
      bestWord: engine.bestWord,
      bestWordScore: engine.bestWordScore,
      starsPreview: engine.starsPreview,
      hintsLeft: engine.hintsLeft,
      shufflesLeft: engine.shufflesLeft,
      undosLeft: engine.undosLeft,
      canUndo: engine.canUndo,
      hasUndoMove: engine.hasUndoMove,
      isCurrentWordValid: false,
      validityStatus: WordValidityStatus.empty,
      clearViolatedRule: true,
      potentialScore: 0,
      feedbackMessage: feedbackMessage,
      clearFeedback: clearFeedback,
      clearLastResult: clearLastResult,
      clearDefinition: clearDefinition,
    );
    _syncHintAdController(engine);
  }
}

final gameControllerProvider = NotifierProvider<GameController, GameUiState>(
  GameController.new,
);
