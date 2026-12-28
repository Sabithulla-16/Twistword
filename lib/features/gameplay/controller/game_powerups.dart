part of 'game_controller.dart';

/// Power-up, ad-refill, Store-bag consumption, and paid-charge refund logic
/// for [GameController].
extension GameControllerPowerUps on GameController {
  void _syncHintAdController(GameEngine engine) {
    ref
        .read(hintAdControllerProvider.notifier)
        .syncFromGame(
          hintsLeft: engine.hintsLeft,
          adRefillsUsed: engine.adRefillsUsed,
          shuffleAdRefillsUsed: engine.shuffleAdRefillsUsed,
        );
  }

  /// Returns unused paid hints, shuffles, and undos to the player's Store bag
  /// **exactly once**. Free and ad-earned charges are never refunded.
  ///
  /// Peeks first so a failed Store write never loses the paid charges, and
  /// immediately clears/persists the refunded state so a later restart cannot
  /// double-credit them.
  Future<void> refundUnusedPaidPowerUps() {
    final engine = _engine;
    if (engine == null) return Future<void>.value();
    if (_refundInFlight != null && _refundInFlightEngine == engine) {
      return _refundInFlight!;
    }
    final op = _doRefundUnusedPaidPowerUps(engine);
    _refundInFlightEngine = engine;
    _refundInFlight = op.whenComplete(() {
      if (_refundInFlightEngine == engine) {
        _refundInFlight = null;
        _refundInFlightEngine = null;
      }
    });
    return _refundInFlight!;
  }

  Future<void> _doRefundUnusedPaidPowerUps(GameEngine engine) async {
    final refund = engine.peekUnusedPaidPowerUps();
    if (refund.hints == 0 && refund.shuffles == 0 && refund.undos == 0) return;
    await ref
        .read(progressNotifierProvider.notifier)
        .refundStoredPowerUps(
          hints: refund.hints,
          shuffles: refund.shuffles,
          undos: refund.undos,
        );
    engine.claimUnusedPaidPowerUps();
    await _clearActiveSave();
  }

  void hint() {
    final engine = _engine;
    if (engine == null || _state.phase != ControllerPhase.playing) return;
    final outcome = engine.requestHint(_state.selectedPath);
    switch (outcome.type) {
      case HintOutcomeType.noCharges:
        return;
      case HintOutcomeType.noWordsAvailable:
      case HintOutcomeType.wordAlreadyComplete:
        _state = _state.copyWith(feedbackMessage: outcome.message);
        return;
      case HintOutcomeType.deadEndBacktrack:
        _audio.playSfx(SoundEffect.tap);
        _haptics.light();
        _state = _state.copyWith(
          hintPath: outcome.revealedTiles,
          hintStartOrder: outcome.startOrder,
          feedbackMessage: outcome.message,
        );
        return;
      case HintOutcomeType.revealed:
        _audio.playSfx(SoundEffect.select);
        _haptics.light();
        _state = _state.copyWith(
          hintPath: outcome.revealedTiles,
          hintStartOrder: outcome.startOrder,
          hintsLeft: engine.hintsLeft,
          clearFeedback: true,
        );
        if (outcome.consumedCharge) {
          unawaited(saveSnapshotNow());
          _syncHintAdController(engine);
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
    _state = _state.copyWith(hintsLeft: engine.hintsLeft);
    await saveSnapshotNow();
    _syncHintAdController(engine);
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
    _state = _state.copyWith(shufflesLeft: engine.shufflesLeft);
    await saveSnapshotNow();
    _syncHintAdController(engine);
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
    _state = _state.copyWith(hintsLeft: engine.hintsLeft);
    await saveSnapshotNow();
    _syncHintAdController(engine);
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
    _state = _state.copyWith(hintsLeft: engine.hintsLeft);
    await saveSnapshotNow();
    _syncHintAdController(engine);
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
    _state = _state.copyWith(shufflesLeft: engine.shufflesLeft);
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
    _state = _state.copyWith(shufflesLeft: engine.shufflesLeft);
    await saveSnapshotNow();
    return true;
  }

  /// Consumes 1 stored undo from the player's Store bag (when there is a move
  /// to undo).
  Future<bool> useStoredUndo() async {
    final engine = _engine;
    if (engine == null || !engine.hasUndoMove) return false;
    final taken = await ref
        .read(progressNotifierProvider.notifier)
        .consumeStoredPowerUp(undos: 1);
    if (taken <= 0) return false;
    engine.grantPurchasedUndos(taken);
    _state = _state.copyWith(
      undosLeft: engine.undosLeft,
      canUndo: engine.canUndo,
      hasUndoMove: engine.hasUndoMove,
    );
    await saveSnapshotNow();
    return true;
  }

  /// Purchases [GameConfig.undoPackSize] undos with coins mid-level.
  Future<bool> buyInGameUndos() async {
    final engine = _engine;
    if (engine == null || !engine.hasUndoMove) return false;
    final ok = await ref
        .read(progressNotifierProvider.notifier)
        .buyPowerUp(cost: GameConfig.undoPackPrice);
    if (!ok) return false;
    engine.grantPurchasedUndos(GameConfig.undoPackSize);
    _state = _state.copyWith(
      undosLeft: engine.undosLeft,
      canUndo: engine.canUndo,
      hasUndoMove: engine.hasUndoMove,
    );
    await saveSnapshotNow();
    return true;
  }

  Future<void> shuffle() async {
    final engine = _engine;
    if (engine == null || _state.phase != ControllerPhase.playing) return;
    final res = engine.shuffle();
    if (!res.success) {
      if (res.message != null) {
        _state = _state.copyWith(feedbackMessage: res.message);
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

  /// Undoes the last move. If in-level undos reached 0 and there is still a
  /// move to undo, automatically uses 1 stored undo from the Store bag.
  Future<void> undo() async {
    final engine = _engine;
    if (engine == null ||
        (_state.phase != ControllerPhase.playing &&
            _state.phase != ControllerPhase.noWayForward)) {
      return;
    }
    if (!engine.hasUndoMove) return;

    var usedStored = false;
    if (!engine.canUndo) {
      usedStored = await useStoredUndo();
      if (!usedStored) return;
    }

    if (!engine.undo()) return;
    _audio.playSfx(SoundEffect.tap);
    _haptics.light();
    _syncFromEngine(
      phase: ControllerPhase.playing,
      feedbackMessage: usedStored
          ? 'Move undone (used 1 stored undo)'
          : 'Move undone',
      clearLastResult: true,
      clearDefinition: true,
    );
    await saveSnapshotNow();
  }
}
