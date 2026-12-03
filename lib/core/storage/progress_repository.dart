import 'app_storage_store.dart';
import 'storage_models.dart';

abstract interface class ProgressRepository {
  PlayerProgress loadProgress();
  Future<void> saveProgress(PlayerProgress progress);
  Future<void> markRuleIntroSeen(String ruleId);

  /// Records a completed level, updating best stars/score, unlocking the next
  /// level, and awarding coins only for star improvements (`10 * deltaStars`).
  /// Returns the coins awarded on this completion.
  Future<int> recordLevelCompletion({
    required int levelId,
    required int starsEarned,
    required int score,
    required List<String> newWords,
    required String bestWord,
    required int bestWordScore,
    int totalLevels = 30,
  });

  /// Wipes player progress, stats, and active save while keeping settings.
  Future<void> resetProgress();
}

class PrefsProgressRepository implements ProgressRepository {
  PrefsProgressRepository(this._store);

  final AppStorageStore _store;

  @override
  PlayerProgress loadProgress() => _store.readData().progress;

  @override
  Future<void> saveProgress(PlayerProgress progress) async {
    final current = _store.readData();
    await _store.writeData(current.copyWith(progress: progress));
  }

  @override
  Future<void> markRuleIntroSeen(String ruleId) async {
    final progress = loadProgress();
    if (progress.seenRuleIntros.contains(ruleId)) return;
    final updated = {...progress.seenRuleIntros, ruleId};
    await saveProgress(progress.copyWith(seenRuleIntros: updated));
  }

  @override
  Future<int> recordLevelCompletion({
    required int levelId,
    required int starsEarned,
    required int score,
    required List<String> newWords,
    required String bestWord,
    required int bestWordScore,
    int totalLevels = 30,
  }) async {
    final progress = loadProgress();
    final prev = progress.levels[levelId];
    final clampedStars = starsEarned.clamp(1, 3);
    final prevStars = prev?.stars ?? 0;
    final newStars = clampedStars > prevStars ? clampedStars : prevStars;
    final deltaStars = newStars - prevStars;
    final coinsAwarded = deltaStars * 10;

    final prevBestScore = prev?.bestScore ?? 0;
    final newBestScore = score > prevBestScore ? score : prevBestScore;

    final updatedLevels = Map<int, LevelProgress>.from(progress.levels);
    updatedLevels[levelId] = LevelProgress(
      stars: newStars,
      bestScore: newBestScore,
      completedAt: DateTime.now().toUtc().toIso8601String(),
    );

    final totalStars = updatedLevels.values.fold<int>(
      0,
      (sum, lp) => sum + lp.stars,
    );

    final nextUnlocked = (levelId + 1).clamp(1, totalLevels);
    final highestUnlocked = nextUnlocked > progress.highestUnlockedLevel
        ? nextUnlocked
        : progress.highestUnlockedLevel;

    final collectionSet = LinkedHashSetWrapper.merge(
      progress.wordCollection,
      newWords,
    );

    final prevStats = progress.stats;
    final updatedBestWord = bestWordScore > prevStats.bestWordScore
        ? bestWord
        : prevStats.bestWord;
    final updatedBestWordScore = bestWordScore > prevStats.bestWordScore
        ? bestWordScore
        : prevStats.bestWordScore;

    final updatedProgress = progress.copyWith(
      highestUnlockedLevel: highestUnlocked,
      levels: updatedLevels,
      totalStars: totalStars,
      coins: progress.coins + coinsAwarded,
      wordCollection: collectionSet,
      stats: prevStats.copyWith(
        wordsFound: prevStats.wordsFound + newWords.length,
        bestWord: updatedBestWord,
        bestWordScore: updatedBestWordScore,
        levelsCompleted: updatedLevels.length,
      ),
    );

    await saveProgress(updatedProgress);
    return coinsAwarded;
  }

  @override
  Future<void> resetProgress() async {
    final current = _store.readData();
    await _store.writeData(current.copyWith(progress: const PlayerProgress()));
    await _store.clearActiveSave();
  }
}

abstract final class LinkedHashSetWrapper {
  static List<String> merge(List<String> existing, List<String> additions) {
    final seen = <String>{...existing};
    final result = List<String>.from(existing);
    for (final w in additions) {
      final lower = w.toLowerCase();
      if (seen.add(lower)) {
        result.add(lower);
      }
    }
    return result;
  }
}
