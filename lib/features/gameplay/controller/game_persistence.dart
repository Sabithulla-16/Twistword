part of 'game_controller.dart';

/// Active-game snapshot persistence helpers for [GameController].
extension GameControllerPersistence on GameController {
  GameSnapshot? _loadLevelResumeSnapshot(int levelId) {
    final saved = _saveRepo.loadActiveSave();
    if (saved == null || saved.levelId != levelId) return null;
    try {
      return GameSnapshot.fromJson(saved.snapshot);
    } catch (_) {
      return null;
    }
  }

  GameSnapshot? _loadDailyResumeSnapshot(String dateKey) {
    final saved = _dailyRepo.loadActiveDailySave();
    if (saved == null || saved.dateKey != dateKey) return null;
    try {
      return GameSnapshot.fromJson(saved.snapshot);
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearActiveSave() async {
    if (_state.isDaily) {
      await _dailyRepo.clearActiveDailyGame();
      ref.read(dailyNotifierProvider.notifier).refreshActiveSaveFlag();
    } else {
      await _saveRepo.clearActiveSave();
    }
  }

  Future<void> saveSnapshotNow() async {
    final engine = _engine;
    if (engine == null ||
        (engine.status != GameStatus.playing &&
            engine.status != GameStatus.noWayForward)) {
      return;
    }
    if (_state.isDaily && _state.dailyDateKey != null) {
      await _dailyRepo.saveActiveDailyGame(
        ActiveDailySave(
          dateKey: _state.dailyDateKey!,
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
}
