import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/progress_repository.dart';
import '../../core/storage/storage_models.dart';
import '../../core/storage/storage_providers.dart';
import '../gameplay/models/game_config.dart';

/// Reactive Riverpod notifier for [PlayerProgress].
class ProgressNotifier extends Notifier<PlayerProgress> {
  late ProgressRepository _repo;

  @override
  PlayerProgress build() {
    _repo = ref.watch(progressRepositoryProvider);
    return _repo.loadProgress();
  }

  void refresh() {
    state = _repo.loadProgress();
  }

  Future<void> markRuleIntroSeen(String ruleId) async {
    await _repo.markRuleIntroSeen(ruleId);
    state = _repo.loadProgress();
  }

  Future<void> recordWordFound({
    required String word,
    required int score,
    required int levelId,
  }) async {
    await _repo.recordWordFound(word: word, score: score, levelId: levelId);
    state = _repo.loadProgress();
  }

  Future<int> recordLevelCompletion({
    required int levelId,
    required int starsEarned,
    required int score,
    required List<String> newWords,
    required String bestWord,
    required int bestWordScore,
    int totalLevels = GameConfig.totalLevels,
  }) async {
    final coins = await _repo.recordLevelCompletion(
      levelId: levelId,
      starsEarned: starsEarned,
      score: score,
      newWords: newWords,
      bestWord: bestWord,
      bestWordScore: bestWordScore,
      totalLevels: totalLevels,
    );
    state = _repo.loadProgress();
    return coins;
  }

  Future<void> pruneInvalidWords(bool Function(String word) isValid) async {
    await _repo.pruneInvalidWords(isValid);
    state = _repo.loadProgress();
  }

  Future<bool> buyPowerUp({
    required int cost,
    int addHints = 0,
    int addShuffles = 0,
    int addUndos = 0,
    int addStreakFreezes = 0,
  }) async {
    final ok = await _repo.buyPowerUp(
      cost: cost,
      addHints: addHints,
      addShuffles: addShuffles,
      addUndos: addUndos,
      addStreakFreezes: addStreakFreezes,
    );
    if (ok) state = _repo.loadProgress();
    return ok;
  }

  Future<int> consumeStoredPowerUp({
    int hints = 0,
    int shuffles = 0,
    int undos = 0,
  }) async {
    final taken = await _repo.consumeStoredPowerUp(
      hints: hints,
      shuffles: shuffles,
      undos: undos,
    );
    if (taken > 0) state = _repo.loadProgress();
    return taken;
  }

  Future<void> refundStoredPowerUps({
    int hints = 0,
    int shuffles = 0,
    int undos = 0,
  }) async {
    if (hints <= 0 && shuffles <= 0 && undos <= 0) return;
    await _repo.refundStoredPowerUps(
      hints: hints,
      shuffles: shuffles,
      undos: undos,
    );
    state = _repo.loadProgress();
  }

  Future<bool> buyOrSelectTheme({
    required String themeId,
    required int cost,
  }) async {
    final ok = await _repo.buyOrSelectTheme(themeId: themeId, cost: cost);
    if (ok) state = _repo.loadProgress();
    return ok;
  }

  Future<void> resetProgress() async {
    await _repo.resetProgress();
    state = _repo.loadProgress();
  }
}

final progressNotifierProvider =
    NotifierProvider<ProgressNotifier, PlayerProgress>(ProgressNotifier.new);
