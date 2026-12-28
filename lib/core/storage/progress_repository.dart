import '../../features/gameplay/models/game_config.dart';
import 'app_storage_store.dart';
import 'storage_models.dart';

abstract interface class ProgressRepository {
  PlayerProgress loadProgress();
  Future<void> saveProgress(PlayerProgress progress);
  Future<void> markRuleIntroSeen(String ruleId);

  /// Records a single discovered word immediately upon valid submission.
  Future<void> recordWordFound({
    required String word,
    required int score,
    required int levelId,
  });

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
    int totalLevels = GameConfig.totalLevels,
  });

  /// Removes any saved words (collection, entries, bestWord) that are no
  /// longer in the active dictionary.
  Future<void> pruneInvalidWords(bool Function(String word) isValid);

  /// Wipes player progress, stats, and active save while keeping settings.
  Future<void> resetProgress();

  /// Increments [PlayerStats.adsWatched] by 1.
  Future<void> recordAdWatched();

  /// Marks the first-time ad-hint tooltip as seen.
  Future<void> markAdHintTooltipSeen();

  /// Deducts [cost] coins and grants store power-ups; returns false if
  /// insufficient coins.
  Future<bool> buyPowerUp({
    required int cost,
    int addHints = 0,
    int addShuffles = 0,
    int addUndos = 0,
    int addStreakFreezes = 0,
  });

  /// Consumes stored inventory power-up charges; returns actual consumed count.
  Future<int> consumeStoredPowerUp({
    int hints = 0,
    int shuffles = 0,
    int undos = 0,
  });

  /// Returns unused paid power-ups to the player's Store bag.
  Future<void> refundStoredPowerUps({
    int hints = 0,
    int shuffles = 0,
    int undos = 0,
  });

  /// Unlocks (if needed) and equips [themeId]; returns false if insufficient coins.
  Future<bool> buyOrSelectTheme({required String themeId, required int cost});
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
    int totalLevels = GameConfig.totalLevels,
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
    final updatedEntries = Map<String, WordEntry>.from(progress.wordEntries);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    for (final w in newWords) {
      final upper = w.trim().toUpperCase();
      if (upper.isEmpty) continue;
      if (!updatedEntries.containsKey(upper)) {
        updatedEntries[upper] = WordEntry(
          word: upper,
          firstFoundAt: nowIso,
          timesFound: 1,
          bestScore: upper == bestWord.toUpperCase() ? bestWordScore : 0,
          levelId: levelId,
        );
      }
    }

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
      wordEntries: updatedEntries,
      stats: prevStats.copyWith(
        wordsFound: updatedEntries.length,
        bestWord: updatedBestWord,
        bestWordScore: updatedBestWordScore,
        levelsCompleted: updatedLevels.length,
      ),
    );

    await saveProgress(updatedProgress);
    return coinsAwarded;
  }

  @override
  Future<void> recordWordFound({
    required String word,
    required int score,
    required int levelId,
  }) async {
    final upper = word.trim().toUpperCase();
    if (upper.isEmpty) return;
    final progress = loadProgress();
    final collectionSet = LinkedHashSetWrapper.merge(progress.wordCollection, [
      upper,
    ]);
    final updatedEntries = Map<String, WordEntry>.from(progress.wordEntries);
    final existing = updatedEntries[upper];
    if (existing == null) {
      updatedEntries[upper] = WordEntry(
        word: upper,
        firstFoundAt: DateTime.now().toUtc().toIso8601String(),
        timesFound: 1,
        bestScore: score,
        levelId: levelId,
      );
    } else {
      updatedEntries[upper] = existing.copyWith(
        timesFound: existing.timesFound + 1,
        bestScore: score > existing.bestScore ? score : existing.bestScore,
      );
    }

    final prevStats = progress.stats;
    await saveProgress(
      progress.copyWith(
        wordCollection: collectionSet,
        wordEntries: updatedEntries,
        stats: prevStats.copyWith(
          wordsFound: updatedEntries.length,
          bestWord: score > prevStats.bestWordScore
              ? upper
              : prevStats.bestWord,
          bestWordScore: score > prevStats.bestWordScore
              ? score
              : prevStats.bestWordScore,
        ),
      ),
    );
  }

  @override
  Future<void> pruneInvalidWords(bool Function(String word) isValid) async {
    final progress = loadProgress();
    final filteredCollection = progress.wordCollection
        .where((w) => isValid(w))
        .toList();
    final filteredEntries = <String, WordEntry>{};
    for (final entry in progress.wordEntries.entries) {
      if (isValid(entry.key)) {
        filteredEntries[entry.key] = entry.value;
      }
    }
    if (filteredCollection.length == progress.wordCollection.length &&
        filteredEntries.length == progress.wordEntries.length &&
        (progress.stats.bestWord.isEmpty || isValid(progress.stats.bestWord))) {
      return;
    }

    var bestWord = '';
    var bestWordScore = 0;
    for (final entry in filteredEntries.values) {
      if (entry.bestScore > bestWordScore) {
        bestWord = entry.word;
        bestWordScore = entry.bestScore;
      }
    }

    await saveProgress(
      progress.copyWith(
        wordCollection: filteredCollection,
        wordEntries: filteredEntries,
        stats: progress.stats.copyWith(
          wordsFound: filteredEntries.length,
          bestWord: bestWord,
          bestWordScore: bestWordScore,
        ),
      ),
    );
  }

  @override
  Future<void> resetProgress() async {
    final current = _store.readData();
    await _store.writeData(
      current.copyWith(
        progress: const PlayerProgress(),
        daily: const DailyProgress(),
      ),
    );
    await _store.clearActiveSave();
    await _store.clearActiveDailySave();
  }

  @override
  Future<void> recordAdWatched() async {
    final progress = loadProgress();
    await saveProgress(
      progress.copyWith(
        stats: progress.stats.copyWith(
          adsWatched: progress.stats.adsWatched + 1,
        ),
      ),
    );
  }

  @override
  Future<void> markAdHintTooltipSeen() async {
    final progress = loadProgress();
    if (progress.adHintTooltipSeen) return;
    await saveProgress(progress.copyWith(adHintTooltipSeen: true));
  }

  @override
  Future<bool> buyPowerUp({
    required int cost,
    int addHints = 0,
    int addShuffles = 0,
    int addUndos = 0,
    int addStreakFreezes = 0,
  }) async {
    final progress = loadProgress();
    if (cost < 0 || progress.coins < cost) return false;
    await saveProgress(
      progress.copyWith(
        coins: progress.coins - cost,
        storedHints: progress.storedHints + addHints,
        storedShuffles: progress.storedShuffles + addShuffles,
        storedUndos: progress.storedUndos + addUndos,
        streakFreezes: progress.streakFreezes + addStreakFreezes,
      ),
    );
    return true;
  }

  @override
  Future<int> consumeStoredPowerUp({
    int hints = 0,
    int shuffles = 0,
    int undos = 0,
  }) async {
    final progress = loadProgress();
    var consumed = 0;
    var nextHints = progress.storedHints;
    var nextShuffles = progress.storedShuffles;
    var nextUndos = progress.storedUndos;
    if (hints > 0 && nextHints > 0) {
      final take = hints <= nextHints ? hints : nextHints;
      nextHints -= take;
      consumed += take;
    }
    if (shuffles > 0 && nextShuffles > 0) {
      final take = shuffles <= nextShuffles ? shuffles : nextShuffles;
      nextShuffles -= take;
      consumed += take;
    }
    if (undos > 0 && nextUndos > 0) {
      final take = undos <= nextUndos ? undos : nextUndos;
      nextUndos -= take;
      consumed += take;
    }
    if (consumed == 0) return 0;
    await saveProgress(
      progress.copyWith(
        storedHints: nextHints,
        storedShuffles: nextShuffles,
        storedUndos: nextUndos,
      ),
    );
    return consumed;
  }

  @override
  Future<void> refundStoredPowerUps({
    int hints = 0,
    int shuffles = 0,
    int undos = 0,
  }) async {
    if (hints <= 0 && shuffles <= 0 && undos <= 0) return;
    final progress = loadProgress();
    await saveProgress(
      progress.copyWith(
        storedHints: (progress.storedHints + hints).clamp(0, 999),
        storedShuffles: (progress.storedShuffles + shuffles).clamp(0, 999),
        storedUndos: (progress.storedUndos + undos).clamp(0, 999),
      ),
    );
  }

  @override
  Future<bool> buyOrSelectTheme({
    required String themeId,
    required int cost,
  }) async {
    final progress = loadProgress();
    if (progress.unlockedThemes.contains(themeId)) {
      if (progress.selectedTheme == themeId) return true;
      await saveProgress(progress.copyWith(selectedTheme: themeId));
      return true;
    }
    if (progress.coins < cost) return false;
    await saveProgress(
      progress.copyWith(
        coins: progress.coins - cost,
        unlockedThemes: {...progress.unlockedThemes, themeId},
        selectedTheme: themeId,
      ),
    );
    return true;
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
