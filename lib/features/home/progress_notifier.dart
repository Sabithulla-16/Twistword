import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/progress_repository.dart';
import '../../core/storage/storage_models.dart';
import '../../core/storage/storage_providers.dart';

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
    int totalLevels = 75,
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

  Future<void> resetProgress() async {
    await _repo.resetProgress();
    state = _repo.loadProgress();
  }
}

final progressNotifierProvider =
    NotifierProvider<ProgressNotifier, PlayerProgress>(ProgressNotifier.new);
