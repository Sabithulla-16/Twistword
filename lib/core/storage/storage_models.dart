import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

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
  });

  final int wordsFound;
  final String bestWord;
  final int bestWordScore;
  final int levelsCompleted;

  PlayerStats copyWith({
    int? wordsFound,
    String? bestWord,
    int? bestWordScore,
    int? levelsCompleted,
  }) {
    return PlayerStats(
      wordsFound: wordsFound ?? this.wordsFound,
      bestWord: bestWord ?? this.bestWord,
      bestWordScore: bestWordScore ?? this.bestWordScore,
      levelsCompleted: levelsCompleted ?? this.levelsCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
    'wordsFound': wordsFound,
    'bestWord': bestWord,
    'bestWordScore': bestWordScore,
    'levelsCompleted': levelsCompleted,
  };

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      wordsFound: (json['wordsFound'] as num?)?.toInt() ?? 0,
      bestWord: json['bestWord'] as String? ?? '',
      bestWordScore: (json['bestWordScore'] as num?)?.toInt() ?? 0,
      levelsCompleted: (json['levelsCompleted'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
    wordsFound,
    bestWord,
    bestWordScore,
    levelsCompleted,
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
  });

  final int highestUnlockedLevel;
  final Map<int, LevelProgress> levels;
  final int totalStars;
  final int coins;
  final Set<String> seenRuleIntros;
  final List<String> wordCollection;
  final Map<String, WordEntry> wordEntries;
  final PlayerStats stats;

  PlayerProgress copyWith({
    int? highestUnlockedLevel,
    Map<int, LevelProgress>? levels,
    int? totalStars,
    int? coins,
    Set<String>? seenRuleIntros,
    List<String>? wordCollection,
    Map<String, WordEntry>? wordEntries,
    PlayerStats? stats,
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

    return PlayerProgress(
      highestUnlockedLevel:
          ((json['highestUnlockedLevel'] as num?)?.toInt() ?? 1).clamp(1, 30),
      levels: parsedLevels,
      totalStars: (json['totalStars'] as num?)?.toInt() ?? 0,
      coins: (json['coins'] as num?)?.toInt() ?? 0,
      seenRuleIntros: seen,
      wordCollection: words,
      wordEntries: parsedEntries,
      stats: stats,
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
  ];
}

/// Versioned root JSON document stored in SharedPreferences.
class AppSaveData extends Equatable {
  const AppSaveData({
    this.version = currentVersion,
    this.onboardingDone = false,
    this.settings = const AppSettings(),
    this.progress = const PlayerProgress(),
  });

  static const int currentVersion = 3;

  final int version;
  final bool onboardingDone;
  final AppSettings settings;
  final PlayerProgress progress;

  AppSaveData copyWith({
    int? version,
    bool? onboardingDone,
    AppSettings? settings,
    PlayerProgress? progress,
  }) {
    return AppSaveData(
      version: version ?? this.version,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      settings: settings ?? this.settings,
      progress: progress ?? this.progress,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'onboardingDone': onboardingDone,
    'settings': settings.toJson(),
    'progress': progress.toJson(),
  };

  factory AppSaveData.fromJson(Map<String, dynamic> json) {
    final ver = (json['version'] as num?)?.toInt();
    // Accept v1/v2 (auto-migrated to v3) and v3; reject unknown/future versions.
    if (ver == null || (ver != 1 && ver != 2 && ver != currentVersion)) {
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
    );
  }

  @override
  List<Object?> get props => [version, onboardingDone, settings, progress];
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
    if (ver != AppSaveData.currentVersion ||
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
