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

    GameSnapshot? resumeSnap;
    if (resumeIfSaved) {
      final saved = _saveRepo.loadActiveSave();
      if (saved != null && saved.levelId == levelId) {
        try {
          resumeSnap = GameSnapshot.fromJson(saved.snapshot);
        } catch (_) {
          resumeSnap = null;
        }
      }
    }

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
    final initialPhase = isResumed
        ? ControllerPhase.paused
        : (_engine!.status == GameStatus.noWayForward
              ? (_engine!.canUndo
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

    GameSnapshot? resumeSnap;
    if (resumeIfSaved) {
      final saved = _dailyRepo.loadActiveDailySave();
      if (saved != null && saved.dateKey == dateKey) {
        try {
          resumeSnap = GameSnapshot.fromJson(saved.snapshot);
        } catch (_) {
          resumeSnap = null;
        }
      }
    }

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
    final initialPhase = isResumed
        ? ControllerPhase.paused
        : (_engine!.status == GameStatus.noWayForward
              ? (_engine!.canUndo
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

    if (result.gameStatus == GameStatus.completed) {
      await _tts.stop();
      if (state.isDaily) {
        await _dailyRepo.clearActiveDailyGame();
      } else {
        await _saveRepo.clearActiveSave();
      }
      _audio.playSfx(SoundEffect.levelComplete);
      state = state.copyWith(phase: ControllerPhase.completed);
    } else if (result.gameStatus == GameStatus.failed ||
        (result.gameStatus == GameStatus.noWayForward && !engine.canUndo)) {
      await _tts.stop();
      if (state.isDaily) {
        await _dailyRepo.clearActiveDailyGame();
      } else {
        await _saveRepo.clearActiveSave();
      }
      _audio.playSfx(SoundEffect.levelFail);
      state = state.copyWith(phase: ControllerPhase.failed);
    } else if (result.gameStatus == GameStatus.noWayForward) {
      await _tts.stop();
      await saveSnapshotNow();
      _audio.playSfx(SoundEffect.invalid);
      state = state.copyWith(phase: ControllerPhase.noWayForward);
    } else {
      await ref
          .read(progressNotifierProvider.notifier)
          .recordWordFound(
            word: result.word,
            score: result.wordScore,
            levelId: engine.level.id,
          );
      await saveSnapshotNow();
      if (ref.read(settingsNotifierProvider).readWordsAloud) {
        unawaited(
          _tts.speakWordAndMeaning(result.word, meaning: activeDef?.meaning),
        );
      }
      state = state.copyWith(phase: ControllerPhase.playing);
    }
  }

  void hint() {
    final engine = _engine;
    if (engine == null || state.phase != ControllerPhase.playing) return;
    final outcome = engine.requestHint(state.selectedPath);
    switch (outcome.type) {
      case HintOutcomeType.noCharges:
        return;
      case HintOutcomeType.noWordsAvailable:
      case HintOutcomeType.wordAlreadyComplete:
        state = state.copyWith(feedbackMessage: outcome.message);
        return;
      case HintOutcomeType.deadEndBacktrack:
        _audio.playSfx(SoundEffect.tap);
        _haptics.light();
        state = state.copyWith(
          hintPath: outcome.revealedTiles,
          hintStartOrder: outcome.startOrder,
          feedbackMessage: outcome.message,
        );
        return;
      case HintOutcomeType.revealed:
        _audio.playSfx(SoundEffect.select);
        _haptics.light();
        state = state.copyWith(
          hintPath: outcome.revealedTiles,
          hintStartOrder: outcome.startOrder,
          hintsLeft: engine.hintsLeft,
          clearFeedback: true,
        );
        if (outcome.consumedCharge) {
          unawaited(saveSnapshotNow());
          ref
              .read(hintAdControllerProvider.notifier)
              .syncFromGame(
                hintsLeft: engine.hintsLeft,
                adRefillsUsed: engine.adRefillsUsed,
              );
        }
        return;
    }
  }

  /// Grants [GameConfig.hintsPerRewardedAd] hint charges after a rewarded ad
  /// completes and persists the snapshot immediately.
  Future<bool> grantAdHintRefill() async {
    final engine = _engine;
    if (engine == null) return false;
    final granted = engine.grantAdHintRefill();
    if (!granted) return false;
    state = state.copyWith(hintsLeft: engine.hintsLeft);
    await saveSnapshotNow();
    ref
        .read(hintAdControllerProvider.notifier)
        .syncFromGame(
          hintsLeft: engine.hintsLeft,
          adRefillsUsed: engine.adRefillsUsed,
        );
    return true;
  }

  /// Grants [GameConfig.shufflesPerRewardedAd] shuffle charges after a
  /// rewarded ad completes.
  Future<bool> grantAdShuffleRefill() async {
    final engine = _engine;
    if (engine == null) return false;
    final granted = engine.grantShuffleRefill(
      GameConfig.shufflesPerRewardedAd,
      countAsAdRefill: true,
    );
    if (!granted) return false;
    state = state.copyWith(shufflesLeft: engine.shufflesLeft);
    await saveSnapshotNow();
    ref
        .read(hintAdControllerProvider.notifier)
        .syncFromGame(
          hintsLeft: engine.hintsLeft,
          adRefillsUsed: engine.adRefillsUsed,
        );
    return true;
  }

  /// Purchases [GameConfig.hintPackSize] hints with coins mid-level.
  Future<bool> buyInGameHints() async {
    final engine = _engine;
    if (engine == null) return false;
    final ok = await ref
        .read(progressNotifierProvider.notifier)
        .buyPowerUp(cost: GameConfig.hintPackPrice);
    if (!ok) return false;
    engine.grantPurchasedHints(GameConfig.hintPackSize);
    state = state.copyWith(hintsLeft: engine.hintsLeft);
    await saveSnapshotNow();
    ref
        .read(hintAdControllerProvider.notifier)
        .syncFromGame(
          hintsLeft: engine.hintsLeft,
          adRefillsUsed: engine.adRefillsUsed,
        );
    return true;
  }

  /// Consumes 1 stored hint from the player's Store bag.
  Future<bool> useStoredHint() async {
    final engine = _engine;
    if (engine == null) return false;
    final taken = await ref
        .read(progressNotifierProvider.notifier)
        .consumeStoredPowerUp(hints: 1);
    if (taken <= 0) return false;
    engine.grantPurchasedHints(taken);
    state = state.copyWith(hintsLeft: engine.hintsLeft);
    await saveSnapshotNow();
    ref
        .read(hintAdControllerProvider.notifier)
        .syncFromGame(
          hintsLeft: engine.hintsLeft,
          adRefillsUsed: engine.adRefillsUsed,
        );
    return true;
  }

  /// Purchases [GameConfig.shufflePackSize] shuffles with coins mid-level.
  Future<bool> buyInGameShuffles() async {
    final engine = _engine;
    if (engine == null) return false;
    final ok = await ref
        .read(progressNotifierProvider.notifier)
        .buyPowerUp(cost: GameConfig.shufflePackPrice);
    if (!ok) return false;
    engine.grantShuffleRefill(GameConfig.shufflePackSize);
    state = state.copyWith(shufflesLeft: engine.shufflesLeft);
    await saveSnapshotNow();
    return true;
  }

  /// Consumes 1 stored shuffle from the player's Store bag.
  Future<bool> useStoredShuffle() async {
    final engine = _engine;
    if (engine == null) return false;
    final taken = await ref
        .read(progressNotifierProvider.notifier)
        .consumeStoredPowerUp(shuffles: 1);
    if (taken <= 0) return false;
    engine.grantShuffleRefill(taken);
    state = state.copyWith(shufflesLeft: engine.shufflesLeft);
    await saveSnapshotNow();
    return true;
  }

  Future<void> shuffle() async {
    final engine = _engine;
    if (engine == null || state.phase != ControllerPhase.playing) return;
    final res = engine.shuffle();
    if (!res.success) {
      if (res.message != null) {
        state = state.copyWith(feedbackMessage: res.message);
      }
      return;
    }
    _audio.playSfx(SoundEffect.clear);
    _haptics.medium();
    _syncFromEngine(
      phase: ControllerPhase.playing,
      feedbackMessage: 'Board shuffled!',
      clearLastResult: true,
    );
    await saveSnapshotNow();
  }

  Future<void> undo() async {
    final engine = _engine;
    if (engine == null ||
        (state.phase != ControllerPhase.playing &&
            state.phase != ControllerPhase.noWayForward)) {
      return;
    }
    if (!engine.undo()) return;
    _audio.playSfx(SoundEffect.tap);
    _haptics.light();
    _syncFromEngine(
      phase: ControllerPhase.playing,
      feedbackMessage: 'Move undone',
      clearLastResult: true,
      clearDefinition: true,
    );
    await saveSnapshotNow();
  }

  Future<void> restart() async {
    final engine = _engine;
    if (engine == null) return;
    _definitionTimer?.cancel();
    await _tts.stop();
    final dict = _dictionary;
    final generated = dict != null
        ? await BoardGenerator.generateAsync(engine.level, dict)
        : null;
    engine.restart(generated);
    if (state.isDaily) {
      await _dailyRepo.clearActiveDailyGame();
      ref.read(dailyNotifierProvider.notifier).refreshActiveSaveFlag();
    } else {
      await _saveRepo.clearActiveSave();
    }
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
    if (state.isDaily) {
      await _dailyRepo.clearActiveDailyGame();
      ref.read(dailyNotifierProvider.notifier).refreshActiveSaveFlag();
    } else {
      await _saveRepo.clearActiveSave();
    }
    _audio.setMusicDucked(false);
    _engine = null;
    state = const GameUiState();
  }

  Future<void> saveSnapshotNow() async {
    final engine = _engine;
    if (engine == null ||
        (engine.status != GameStatus.playing &&
            engine.status != GameStatus.noWayForward)) {
      return;
    }
    if (state.isDaily && state.dailyDateKey != null) {
      await _dailyRepo.saveActiveDailyGame(
        ActiveDailySave(
          dateKey: state.dailyDateKey!,
          snapshot: engine.snapshot().toJson(),
        ),
      );
      ref.read(dailyNotifierProvider.notifier).refreshActiveSaveFlag();
    } else {
      await _saveRepo.saveActiveGame(
        ActiveGameSave(
          levelId: engine.level.id,
          snapshot: engine.snapshot().toJson(),
        ),
      );
    }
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
      isCurrentWordValid: false,
      validityStatus: WordValidityStatus.empty,
      clearViolatedRule: true,
      potentialScore: 0,
      feedbackMessage: feedbackMessage,
      clearFeedback: clearFeedback,
      clearLastResult: clearLastResult,
      clearDefinition: clearDefinition,
    );
    ref
        .read(hintAdControllerProvider.notifier)
        .syncFromGame(
          hintsLeft: engine.hintsLeft,
          adRefillsUsed: engine.adRefillsUsed,
        );
  }
}

final gameControllerProvider = NotifierProvider<GameController, GameUiState>(
  GameController.new,
);
