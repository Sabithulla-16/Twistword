import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twistword/core/storage/app_storage_store.dart';
import 'package:twistword/core/storage/game_save_repository.dart';
import 'package:twistword/core/storage/progress_repository.dart';
import 'package:twistword/core/storage/settings_repository.dart';
import 'package:twistword/core/storage/storage_models.dart';

void main() {
  late SharedPreferences prefs;
  late AppStorageStore store;
  late PrefsSettingsRepository settingsRepo;
  late PrefsProgressRepository progressRepo;
  late PrefsGameSaveRepository saveRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = AppStorageStore(prefs);
    settingsRepo = PrefsSettingsRepository(store);
    progressRepo = PrefsProgressRepository(store);
    saveRepo = PrefsGameSaveRepository(store);
  });

  test('Settings and onboarding round-trip', () async {
    expect(settingsRepo.isOnboardingDone(), isFalse);
    expect(settingsRepo.loadSettings(), const AppSettings());

    await settingsRepo.setOnboardingDone(true);
    await settingsRepo.saveSettings(
      const AppSettings(
        sfx: false,
        music: false,
        vibration: true,
        themeMode: ThemeMode.dark,
        showDefinitions: false,
        confirmRestart: false,
      ),
    );

    expect(settingsRepo.isOnboardingDone(), isTrue);
    final loaded = settingsRepo.loadSettings();
    expect(loaded.sfx, isFalse);
    expect(loaded.music, isFalse);
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.showDefinitions, isFalse);
    expect(loaded.confirmRestart, isFalse);
  });

  test('Corrupt JSON and unknown version fall back to defaults', () async {
    await prefs.setString(AppStorageStore.dataKey, '{not valid json');
    expect(store.readData(), const AppSaveData());

    await prefs.setString(
      AppStorageStore.dataKey,
      '{"version": 999, "onboardingDone": true}',
    );
    expect(store.readData(), const AppSaveData());

    await prefs.setString(AppStorageStore.activeSaveKey, 'corrupt');
    expect(saveRepo.loadActiveSave(), isNull);
  });

  test(
    'Level completion best-of semantics, coins, and word collection',
    () async {
      final coins1 = await progressRepo.recordLevelCompletion(
        levelId: 1,
        starsEarned: 2,
        score: 140,
        newWords: ['star', 'tone', 'STAR'],
        bestWord: 'stone',
        bestWordScore: 30,
      );
      expect(coins1, 20);

      var p = progressRepo.loadProgress();
      expect(p.highestUnlockedLevel, 2);
      expect(p.totalStars, 2);
      expect(p.coins, 20);
      expect(p.levels[1]?.stars, 2);
      expect(p.levels[1]?.bestScore, 140);
      expect(p.wordCollection, ['star', 'tone']);

      // Replay with lower stars & score: best-of preserved, 0 extra coins
      final coins2 = await progressRepo.recordLevelCompletion(
        levelId: 1,
        starsEarned: 1,
        score: 100,
        newWords: ['rate'],
        bestWord: 'rate',
        bestWordScore: 20,
      );
      expect(coins2, 0);
      p = progressRepo.loadProgress();
      expect(p.levels[1]?.stars, 2);
      expect(p.levels[1]?.bestScore, 140);
      expect(p.coins, 20);

      // Replay with 3 stars: pays only delta (1 * 10 = 10)
      final coins3 = await progressRepo.recordLevelCompletion(
        levelId: 1,
        starsEarned: 3,
        score: 210,
        newWords: [],
        bestWord: 'stone',
        bestWordScore: 30,
      );
      expect(coins3, 10);
      p = progressRepo.loadProgress();
      expect(p.levels[1]?.stars, 3);
      expect(p.levels[1]?.bestScore, 210);
      expect(p.totalStars, 3);
      expect(p.coins, 30);
    },
  );

  test(
    'Active game save round-trip and resetProgress keeps settings',
    () async {
      await settingsRepo.saveSettings(
        const AppSettings(themeMode: ThemeMode.dark, sfx: false),
      );
      await settingsRepo.setOnboardingDone(true);
      await progressRepo.markRuleIntroSeen('no_letter');
      await progressRepo.recordLevelCompletion(
        levelId: 1,
        starsEarned: 3,
        score: 180,
        newWords: ['star'],
        bestWord: 'star',
        bestWordScore: 30,
      );
      await saveRepo.saveActiveGame(
        const ActiveGameSave(levelId: 2, snapshot: {'score': 50}),
      );

      expect(saveRepo.loadActiveSave()?.levelId, 2);

      await progressRepo.resetProgress();

      expect(saveRepo.loadActiveSave(), isNull);
      expect(progressRepo.loadProgress(), const PlayerProgress());
      expect(settingsRepo.loadSettings().themeMode, ThemeMode.dark);
      expect(settingsRepo.loadSettings().sfx, isFalse);
      expect(settingsRepo.isOnboardingDone(), isTrue);
    },
  );

  test(
    'Schema v1 migrates cleanly to v2 and recordWordFound tracks metadata',
    () async {
      await prefs.setString(
        AppStorageStore.dataKey,
        '{"version":1,"onboardingDone":true,"settings":{"sfx":false,"themeMode":"dark"},"progress":{"highestUnlockedLevel":3,"wordCollection":["star","stone"]}}',
      );
      final migrated = store.readData();
      expect(migrated.version, AppSaveData.currentVersion);
      expect(migrated.onboardingDone, isTrue);
      expect(migrated.settings.sfx, isFalse);
      expect(migrated.settings.readWordsAloud, isFalse);
      expect(migrated.settings.readMeaning, isTrue);
      expect(migrated.progress.highestUnlockedLevel, 3);
      expect(
        migrated.progress.wordEntries.keys,
        containsAll(['STAR', 'STONE']),
      );

      await progressRepo.recordWordFound(word: 'STAR', score: 25, levelId: 3);
      // Old v1/v2 active saves are safely discarded on schema v3.
      expect(
        ActiveGameSave.fromJson(const {
          'version': 2,
          'levelId': 1,
          'snapshot': {'score': 10},
        }),
        isNull,
      );
      final p = progressRepo.loadProgress();
      expect(p.wordEntries['STAR']?.timesFound, 2);
      expect(p.wordEntries['STAR']?.bestScore, 25);
    },
  );

  test(
    'pruneInvalidWords removes words missing from strict dictionary',
    () async {
      await progressRepo.recordWordFound(word: 'STAR', score: 20, levelId: 1);
      await progressRepo.recordWordFound(word: 'AAA', score: 99, levelId: 1);
      await progressRepo.pruneInvalidWords((w) => w.toUpperCase() == 'STAR');

      final p = progressRepo.loadProgress();
      expect(p.wordEntries.keys, ['STAR']);
      expect(p.wordCollection, ['star']);
      expect(p.stats.wordsFound, 1);
      expect(p.stats.bestWord, 'STAR');
      expect(p.stats.bestWordScore, 20);
    },
  );

  test(
    'v4 data migrates cleanly to v5 and records adsWatched & tooltip seen',
    () async {
      await prefs.setString(
        AppStorageStore.dataKey,
        '{"version":4,"onboardingDone":true,"progress":{"highestUnlockedLevel":5}}',
      );
      final migrated = store.readData();
      expect(migrated.version, AppSaveData.currentVersion);
      expect(migrated.version, 5);
      expect(migrated.progress.highestUnlockedLevel, 5);
      expect(migrated.progress.stats.adsWatched, 0);
      expect(migrated.progress.adHintTooltipSeen, isFalse);

      await progressRepo.recordAdWatched();
      await progressRepo.markAdHintTooltipSeen();
      final p = progressRepo.loadProgress();
      expect(p.stats.adsWatched, 1);
      expect(p.adHintTooltipSeen, isTrue);

      final v4Active = ActiveGameSave.fromJson(const {
        'version': 4,
        'levelId': 2,
        'snapshot': {'score': 40},
      });
      expect(v4Active, isNotNull);
      expect(v4Active!.version, 5);
    },
  );
}
