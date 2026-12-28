import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../features/gameplay/models/game_config.dart';

enum SpeechRatePreset { slow, normal, fast }

/// Persisted user preferences.
class AppSettings extends Equatable {
  const AppSettings({
    this.sfx = true,
    this.music = true,
    this.vibration = true,
    this.themeMode = ThemeMode.system,
    this.showDefinitions = true,
    this.confirmRestart = true,
    this.readWordsAloud = false,
    this.readMeaning = true,
    this.speechRate = SpeechRatePreset.normal,
  });

  final bool sfx;
  final bool music;
  final bool vibration;
  final ThemeMode themeMode;
  final bool showDefinitions;
  final bool confirmRestart;
  final bool readWordsAloud;
  final bool readMeaning;
  final SpeechRatePreset speechRate;

  AppSettings copyWith({
    bool? sfx,
    bool? music,
    bool? vibration,
    ThemeMode? themeMode,
    bool? showDefinitions,
    bool? confirmRestart,
    bool? readWordsAloud,
    bool? readMeaning,
    SpeechRatePreset? speechRate,
  }) {
    return AppSettings(
      sfx: sfx ?? this.sfx,
      music: music ?? this.music,
      vibration: vibration ?? this.vibration,
      themeMode: themeMode ?? this.themeMode,
      showDefinitions: showDefinitions ?? this.showDefinitions,
      confirmRestart: confirmRestart ?? this.confirmRestart,
      readWordsAloud: readWordsAloud ?? this.readWordsAloud,
      readMeaning: readMeaning ?? this.readMeaning,
      speechRate: speechRate ?? this.speechRate,
    );
  }

  Map<String, dynamic> toJson() => {
    'sfx': sfx,
    'music': music,
    'vibration': vibration,
    'themeMode': themeMode.name,
    'showDefinitions': showDefinitions,
    'confirmRestart': confirmRestart,
    'readWordsAloud': readWordsAloud,
    'readMeaning': readMeaning,
    'speechRate': speechRate.name,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeStr = json['themeMode'] as String?;
    final mode = switch (modeStr) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final rateStr = json['speechRate'] as String?;
    final rate = switch (rateStr) {
      'slow' => SpeechRatePreset.slow,
      'fast' => SpeechRatePreset.fast,
      _ => SpeechRatePreset.normal,
    };
    return AppSettings(
      sfx: json['sfx'] is bool ? json['sfx'] as bool : true,
      music: json['music'] is bool ? json['music'] as bool : true,
      vibration: json['vibration'] is bool ? json['vibration'] as bool : true,
      themeMode: mode,
      showDefinitions: json['showDefinitions'] is bool
          ? json['showDefinitions'] as bool
          : true,
      confirmRestart: json['confirmRestart'] is bool
          ? json['confirmRestart'] as bool
          : true,
      readWordsAloud: json['readWordsAloud'] is bool
          ? json['readWordsAloud'] as bool
          : false,
      readMeaning: json['readMeaning'] is bool
          ? json['readMeaning'] as bool
          : true,
      speechRate: rate,
    );
  }

  @override
  List<Object?> get props => [
    sfx,
    music,
    vibration,
    themeMode,
    showDefinitions,
    confirmRestart,
    readWordsAloud,
    readMeaning,
    speechRate,
  ];
}

/// Best recorded completion data for a single level.
class LevelProgress extends Equatable {
  const LevelProgress({
    required this.stars,
    required this.bestScore,
    required this.completedAt,
  });

  final int stars;
  final int bestScore;
  final String completedAt;

  Map<String, dynamic> toJson() => {
    'stars': stars,
    'bestScore': bestScore,
    'completedAt': completedAt,
  };

  factory LevelProgress.fromJson(Map<String, dynamic> json) {
    return LevelProgress(
      stars: (json['stars'] as num?)?.toInt().clamp(0, 3) ?? 0,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      completedAt: json['completedAt'] as String? ?? '',
    );
  }

  @override
  List<Object?> get props => [stars, bestScore, completedAt];
}

/// Aggregate lifetime player statistics.
class PlayerStats extends Equatable {
  const PlayerStats({
    this.wordsFound = 0,
    this.bestWord = '',
    this.bestWordScore = 0,
    this.levelsCompleted = 0,
    this.adsWatched = 0,
  });

  final int wordsFound;
  final String bestWord;
  final int bestWordScore;
  final int levelsCompleted;
  final int adsWatched;

  PlayerStats copyWith({
    int? wordsFound,
    String? bestWord,
    int? bestWordScore,
    int? levelsCompleted,
    int? adsWatched,
  }) {
    return PlayerStats(
      wordsFound: wordsFound ?? this.wordsFound,
      bestWord: bestWord ?? this.bestWord,
      bestWordScore: bestWordScore ?? this.bestWordScore,
      levelsCompleted: levelsCompleted ?? this.levelsCompleted,
      adsWatched: adsWatched ?? this.adsWatched,
    );
  }

  Map<String, dynamic> toJson() => {
    'wordsFound': wordsFound,
    'bestWord': bestWord,
    'bestWordScore': bestWordScore,
    'levelsCompleted': levelsCompleted,
    'adsWatched': adsWatched,
  };

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      wordsFound: (json['wordsFound'] as num?)?.toInt() ?? 0,
      bestWord: json['bestWord'] as String? ?? '',
      bestWordScore: (json['bestWordScore'] as num?)?.toInt() ?? 0,
      levelsCompleted: (json['levelsCompleted'] as num?)?.toInt() ?? 0,
      adsWatched: (json['adsWatched'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
    wordsFound,
    bestWord,
    bestWordScore,
    levelsCompleted,
    adsWatched,
  ];
}

/// Metadata for a discovered word in the player's Word Collection (v2 schema).
class WordEntry extends Equatable {
  const WordEntry({
    required this.word,
    required this.firstFoundAt,
    this.timesFound = 1,
    this.bestScore = 0,
    this.levelId = 1,
  });

  final String word;
  final String firstFoundAt;
  final int timesFound;
  final int bestScore;
  final int levelId;

  WordEntry copyWith({
    String? word,
    String? firstFoundAt,
    int? timesFound,
    int? bestScore,
    int? levelId,
  }) {
    return WordEntry(
      word: word ?? this.word,
      firstFoundAt: firstFoundAt ?? this.firstFoundAt,
      timesFound: timesFound ?? this.timesFound,
      bestScore: bestScore ?? this.bestScore,
      levelId: levelId ?? this.levelId,
    );
  }

  Map<String, dynamic> toJson() => {
    'word': word,
    'firstFoundAt': firstFoundAt,
    'timesFound': timesFound,
    'bestScore': bestScore,
    'levelId': levelId,
  };

  factory WordEntry.fromJson(Map<String, dynamic> json) {
    return WordEntry(
      word: (json['word'] as String? ?? '').toUpperCase(),
      firstFoundAt: json['firstFoundAt'] as String? ?? '',
      timesFound: (json['timesFound'] as num?)?.toInt() ?? 1,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      levelId: (json['levelId'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  List<Object?> get props => [
    word,
    firstFoundAt,
    timesFound,
    bestScore,
    levelId,
  ];
}

/// Persisted player progression, currencies, and word collection.
class PlayerProgress extends Equatable {
  const PlayerProgress({
    this.highestUnlockedLevel = 1,
    this.levels = const {},
    this.totalStars = 0,
    this.coins = 0,
    this.seenRuleIntros = const {},
    this.wordCollection = const [],
    this.wordEntries = const {},
    this.stats = const PlayerStats(),
    this.adHintTooltipSeen = false,
    this.storedHints = 0,
    this.storedShuffles = 0,
    this.storedUndos = 0,
    this.streakFreezes = 0,
    this.unlockedThemes = const {'classic'},
    this.selectedTheme = 'classic',
  });

  final int highestUnlockedLevel;
  final Map<int, LevelProgress> levels;
  final int totalStars;
  final int coins;
  final Set<String> seenRuleIntros;
  final List<String> wordCollection;
  final Map<String, WordEntry> wordEntries;
  final PlayerStats stats;
  final bool adHintTooltipSeen;
  final int storedHints;
  final int storedShuffles;
  final int storedUndos;
  final int streakFreezes;
  final Set<String> unlockedThemes;
  final String selectedTheme;

  PlayerProgress copyWith({
    int? highestUnlockedLevel,
    Map<int, LevelProgress>? levels,
    int? totalStars,
    int? coins,
    Set<String>? seenRuleIntros,
    List<String>? wordCollection,
    Map<String, WordEntry>? wordEntries,
    PlayerStats? stats,
    bool? adHintTooltipSeen,
    int? storedHints,
    int? storedShuffles,
    int? storedUndos,
    int? streakFreezes,
    Set<String>? unlockedThemes,
    String? selectedTheme,
  }) {
    return PlayerProgress(
      highestUnlockedLevel: highestUnlockedLevel ?? this.highestUnlockedLevel,
      levels: levels ?? this.levels,
      totalStars: totalStars ?? this.totalStars,
      coins: coins ?? this.coins,
      seenRuleIntros: seenRuleIntros ?? this.seenRuleIntros,
      wordCollection: wordCollection ?? this.wordCollection,
      wordEntries: wordEntries ?? this.wordEntries,
      stats: stats ?? this.stats,
      adHintTooltipSeen: adHintTooltipSeen ?? this.adHintTooltipSeen,
      storedHints: storedHints ?? this.storedHints,
      storedShuffles: storedShuffles ?? this.storedShuffles,
      storedUndos: storedUndos ?? this.storedUndos,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      unlockedThemes: unlockedThemes ?? this.unlockedThemes,
      selectedTheme: selectedTheme ?? this.selectedTheme,
    );
  }

  Map<String, dynamic> toJson() => {
    'highestUnlockedLevel': highestUnlockedLevel,
    'levels': levels.map((k, v) => MapEntry(k.toString(), v.toJson())),
    'totalStars': totalStars,
    'coins': coins,
    'seenRuleIntros': seenRuleIntros.toList(),
    'wordCollection': wordCollection,
    'wordEntries': wordEntries.map((k, v) => MapEntry(k, v.toJson())),
    'stats': stats.toJson(),
    'adHintTooltipSeen': adHintTooltipSeen,
    'storedHints': storedHints,
    'storedShuffles': storedShuffles,
    'storedUndos': storedUndos,
    'streakFreezes': streakFreezes,
    'unlockedThemes': unlockedThemes.toList(),
    'selectedTheme': selectedTheme,
  };

  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final rawLevels = json['levels'];
    final parsedLevels = <int, LevelProgress>{};
    if (rawLevels is Map<String, dynamic>) {
      for (final entry in rawLevels.entries) {
        final id = int.tryParse(entry.key);
        if (id != null && entry.value is Map<String, dynamic>) {
          parsedLevels[id] = LevelProgress.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
    }

    final rawSeen = json['seenRuleIntros'];
    final seen = rawSeen is List
        ? rawSeen.whereType<String>().toSet()
        : <String>{};

    final rawWords = json['wordCollection'];
    final words = rawWords is List
        ? rawWords.whereType<String>().toList()
        : <String>[];

    final parsedEntries = <String, WordEntry>{};
    final rawEntries = json['wordEntries'];
    if (rawEntries is Map<String, dynamic>) {
      for (final entry in rawEntries.entries) {
        if (entry.value is Map<String, dynamic>) {
          final parsed = WordEntry.fromJson(
            entry.value as Map<String, dynamic>,
          );
          if (parsed.word.isNotEmpty) {
            parsedEntries[parsed.word] = parsed;
          }
        }
      }
    }
    // Migrate v1 wordCollection strings if wordEntries wasn't present yet.
    for (final w in words) {
      final upper = w.trim().toUpperCase();
      if (upper.isNotEmpty && !parsedEntries.containsKey(upper)) {
        parsedEntries[upper] = WordEntry(
          word: upper,
          firstFoundAt: '',
          timesFound: 1,
          bestScore: 0,
          levelId: 1,
        );
      }
    }

    final rawStats = json['stats'];
    final stats = rawStats is Map<String, dynamic>
        ? PlayerStats.fromJson(rawStats)
        : const PlayerStats();

    final rawUnlockedThemes = json['unlockedThemes'];
    final unlockedThemes = rawUnlockedThemes is List
        ? {'classic', ...rawUnlockedThemes.whereType<String>()}
        : const {'classic'};
    final selectedTheme = json['selectedTheme'] as String? ?? 'classic';

    return PlayerProgress(
      highestUnlockedLevel:
          ((json['highestUnlockedLevel'] as num?)?.toInt() ?? 1).clamp(
            1,
            GameConfig.totalLevels,
          ),
      levels: parsedLevels,
      totalStars: (json['totalStars'] as num?)?.toInt() ?? 0,
      coins: (json['coins'] as num?)?.toInt() ?? 0,
      seenRuleIntros: seen,
      wordCollection: words,
      wordEntries: parsedEntries,
      stats: stats,
      adHintTooltipSeen: json['adHintTooltipSeen'] is bool
          ? json['adHintTooltipSeen'] as bool
          : false,
      storedHints: (json['storedHints'] as num?)?.toInt().clamp(0, 999) ?? 0,
      storedShuffles:
          (json['storedShuffles'] as num?)?.toInt().clamp(0, 999) ?? 0,
      storedUndos: (json['storedUndos'] as num?)?.toInt().clamp(0, 999) ?? 0,
      streakFreezes: (json['streakFreezes'] as num?)?.toInt().clamp(0, 99) ?? 0,
      unlockedThemes: unlockedThemes,
      selectedTheme: unlockedThemes.contains(selectedTheme)
          ? selectedTheme
          : 'classic',
    );
  }

  @override
  List<Object?> get props => [
    highestUnlockedLevel,
    levels,
    totalStars,
    coins,
    seenRuleIntros,
    wordCollection,
    wordEntries,
    stats,
    adHintTooltipSeen,
    storedHints,
    storedShuffles,
    storedUndos,
    streakFreezes,
    unlockedThemes,
    selectedTheme,
  ];
}

/// Completion status of a single calendar day in Daily Challenge.
enum DailyDayStatus { inProgress, completed, failed }

/// Persisted record for a single date (`yyyy-MM-dd`) in Daily Challenge.
class DailyDayRecord extends Equatable {
  const DailyDayRecord({
    required this.status,
    this.stars = 0,
    this.score = 0,
    this.movesUsed = 0,
    this.completedAt = '',
    this.coinsAwarded = 0,
  });

  final DailyDayStatus status;
  final int stars;
  final int score;
  final int movesUsed;
  final String completedAt;
  final int coinsAwarded;

  DailyDayRecord copyWith({
    DailyDayStatus? status,
    int? stars,
    int? score,
    int? movesUsed,
    String? completedAt,
    int? coinsAwarded,
  }) {
    return DailyDayRecord(
      status: status ?? this.status,
      stars: stars ?? this.stars,
      score: score ?? this.score,
      movesUsed: movesUsed ?? this.movesUsed,
      completedAt: completedAt ?? this.completedAt,
      coinsAwarded: coinsAwarded ?? this.coinsAwarded,
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'stars': stars,
    'score': score,
    'movesUsed': movesUsed,
    'completedAt': completedAt,
    'coinsAwarded': coinsAwarded,
  };

  factory DailyDayRecord.fromJson(Map<String, dynamic> json) {
    final statusStr = json['status'] as String?;
    final status = switch (statusStr) {
      'completed' => DailyDayStatus.completed,
      'failed' => DailyDayStatus.failed,
      _ => DailyDayStatus.inProgress,
    };
    return DailyDayRecord(
      status: status,
      stars: (json['stars'] as num?)?.toInt().clamp(0, 3) ?? 0,
      score: (json['score'] as num?)?.toInt() ?? 0,
      movesUsed: (json['movesUsed'] as num?)?.toInt() ?? 0,
      completedAt: json['completedAt'] as String? ?? '',
      coinsAwarded: (json['coinsAwarded'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
    status,
    stars,
    score,
    movesUsed,
    completedAt,
    coinsAwarded,
  ];
}

/// Persisted Daily Challenge history, streaks, and clock guard.
class DailyProgress extends Equatable {
  const DailyProgress({
    this.history = const {},
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.totalCompleted = 0,
    this.bestScore = 0,
    this.lastCompletedDate,
    this.streakCoveredThroughDate,
    this.maxDateSeen,
    this.streakEndedNotice = false,
  });

  final Map<String, DailyDayRecord> history;
  final int currentStreak;
  final int bestStreak;
  final int totalCompleted;
  final int bestScore;
  final String? lastCompletedDate;
  final String? streakCoveredThroughDate;
  final String? maxDateSeen;
  final bool streakEndedNotice;

  DailyProgress copyWith({
    Map<String, DailyDayRecord>? history,
    int? currentStreak,
    int? bestStreak,
    int? totalCompleted,
    int? bestScore,
    String? lastCompletedDate,
    bool clearLastCompletedDate = false,
    String? streakCoveredThroughDate,
    bool clearStreakCoveredThroughDate = false,
    String? maxDateSeen,
    bool? streakEndedNotice,
  }) {
    return DailyProgress(
      history: history ?? this.history,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      totalCompleted: totalCompleted ?? this.totalCompleted,
      bestScore: bestScore ?? this.bestScore,
      lastCompletedDate: clearLastCompletedDate
          ? null
          : (lastCompletedDate ?? this.lastCompletedDate),
      streakCoveredThroughDate: clearStreakCoveredThroughDate
          ? null
          : (streakCoveredThroughDate ?? this.streakCoveredThroughDate),
      maxDateSeen: maxDateSeen ?? this.maxDateSeen,
      streakEndedNotice: streakEndedNotice ?? this.streakEndedNotice,
    );
  }

  Map<String, dynamic> toJson() => {
    'history': history.map((k, v) => MapEntry(k, v.toJson())),
    'currentStreak': currentStreak,
    'bestStreak': bestStreak,
    'totalCompleted': totalCompleted,
    'bestScore': bestScore,
    if (lastCompletedDate != null) 'lastCompletedDate': lastCompletedDate,
    if (streakCoveredThroughDate != null)
      'streakCoveredThroughDate': streakCoveredThroughDate,
    if (maxDateSeen != null) 'maxDateSeen': maxDateSeen,
    if (streakEndedNotice) 'streakEndedNotice': true,
  };

  factory DailyProgress.fromJson(Map<String, dynamic> json) {
    final parsedHistory = <String, DailyDayRecord>{};
    final rawHist = json['history'];
    if (rawHist is Map<String, dynamic>) {
      for (final e in rawHist.entries) {
        if (e.value is Map<String, dynamic>) {
          parsedHistory[e.key] = DailyDayRecord.fromJson(
            e.value as Map<String, dynamic>,
          );
        }
      }
    }
    return DailyProgress(
      history: parsedHistory,
      currentStreak: (json['currentStreak'] as num?)?.toInt() ?? 0,
      bestStreak: (json['bestStreak'] as num?)?.toInt() ?? 0,
      totalCompleted: (json['totalCompleted'] as num?)?.toInt() ?? 0,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      lastCompletedDate: json['lastCompletedDate'] as String?,
      streakCoveredThroughDate: json['streakCoveredThroughDate'] as String?,
      maxDateSeen: json['maxDateSeen'] as String?,
      streakEndedNotice: json['streakEndedNotice'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [
    history,
    currentStreak,
    bestStreak,
    totalCompleted,
    bestScore,
    lastCompletedDate,
    streakCoveredThroughDate,
    maxDateSeen,
    streakEndedNotice,
  ];
}

/// Versioned root JSON document stored in SharedPreferences.
class AppSaveData extends Equatable {
  const AppSaveData({
    this.version = currentVersion,
    this.onboardingDone = false,
    this.settings = const AppSettings(),
    this.progress = const PlayerProgress(),
    this.daily = const DailyProgress(),
  });

  static const int currentVersion = 5;

  final int version;
  final bool onboardingDone;
  final AppSettings settings;
  final PlayerProgress progress;
  final DailyProgress daily;

  AppSaveData copyWith({
    int? version,
    bool? onboardingDone,
    AppSettings? settings,
    PlayerProgress? progress,
    DailyProgress? daily,
  }) {
    return AppSaveData(
      version: version ?? this.version,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      settings: settings ?? this.settings,
      progress: progress ?? this.progress,
      daily: daily ?? this.daily,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'onboardingDone': onboardingDone,
    'settings': settings.toJson(),
    'progress': progress.toJson(),
    'daily': daily.toJson(),
  };

  factory AppSaveData.fromJson(Map<String, dynamic> json) {
    final ver = (json['version'] as num?)?.toInt();
    // Accept v1-v4 (auto-migrated to v5) and v5; reject unknown/future versions.
    if (ver == null || (ver < 1 || ver > currentVersion)) {
      return const AppSaveData();
    }
    return AppSaveData(
      version: currentVersion,
      onboardingDone: json['onboardingDone'] is bool
          ? json['onboardingDone'] as bool
          : false,
      settings: json['settings'] is Map<String, dynamic>
          ? AppSettings.fromJson(json['settings'] as Map<String, dynamic>)
          : const AppSettings(),
      progress: json['progress'] is Map<String, dynamic>
          ? PlayerProgress.fromJson(json['progress'] as Map<String, dynamic>)
          : const PlayerProgress(),
      daily: json['daily'] is Map<String, dynamic>
          ? DailyProgress.fromJson(json['daily'] as Map<String, dynamic>)
          : const DailyProgress(),
    );
  }

  @override
  List<Object?> get props => [
    version,
    onboardingDone,
    settings,
    progress,
    daily,
  ];
}

/// Persisted in-progress level snapshot for resume-on-relaunch.
class ActiveGameSave extends Equatable {
  const ActiveGameSave({
    required this.levelId,
    required this.snapshot,
    this.version = AppSaveData.currentVersion,
  });

  final int version;
  final int levelId;
  final Map<String, dynamic> snapshot;

  Map<String, dynamic> toJson() => {
    'version': version,
    'levelId': levelId,
    'snapshot': snapshot,
  };

  static ActiveGameSave? fromJson(Map<String, dynamic> json) {
    final ver = (json['version'] as num?)?.toInt();
    final levelId = (json['levelId'] as num?)?.toInt();
    final snap = json['snapshot'];
    if (ver == null ||
        ver < 3 ||
        ver > AppSaveData.currentVersion ||
        levelId == null ||
        snap is! Map<String, dynamic>) {
      return null;
    }
    return ActiveGameSave(
      version: AppSaveData.currentVersion,
      levelId: levelId,
      snapshot: snap,
    );
  }

  @override
  List<Object?> get props => [version, levelId, snapshot];
}

/// Persisted in-progress Daily Challenge snapshot keyed by `dateKey`.
class ActiveDailySave extends Equatable {
  const ActiveDailySave({
    required this.dateKey,
    required this.snapshot,
    this.version = AppSaveData.currentVersion,
  });

  final int version;
  final String dateKey;
  final Map<String, dynamic> snapshot;

  Map<String, dynamic> toJson() => {
    'version': version,
    'dateKey': dateKey,
    'snapshot': snapshot,
  };

  static ActiveDailySave? fromJson(Map<String, dynamic> json) {
    final ver = (json['version'] as num?)?.toInt();
    final dateKey = json['dateKey'] as String?;
    final snap = json['snapshot'];
    if (ver == null ||
        ver < 3 ||
        ver > AppSaveData.currentVersion ||
        dateKey == null ||
        dateKey.isEmpty ||
        snap is! Map<String, dynamic>) {
      return null;
    }
    return ActiveDailySave(
      version: AppSaveData.currentVersion,
      dateKey: dateKey,
      snapshot: snap,
    );
  }

  @override
  List<Object?> get props => [version, dateKey, snapshot];
}
