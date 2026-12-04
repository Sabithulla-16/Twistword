# TwistWord

**Words. Rules. Twists.**

TwistWord is an offline-first, single-player Android word-puzzle game built with **Flutter + Dart**. Every level plants the required words directly into a deterministic 6x6 letter grid: used letters stay **struck out** in-place (no gravity, no refill), so every move shapes the paths that remain.

---

## Features

- **75 Hand-Crafted Levels across 5 Chapters (with Boss Levels every 15th):**
  - Chapter 1: *Word Beginnings* (Levels 1–15)
  - Chapter 2: *Twist Tinkerer* (Levels 16–30)
  - Chapter 3: *Rule Benders* (Levels 31–45)
  - Chapter 4: *Mind Mazes* (Levels 46–60)
  - Chapter 5: *Twist Masters* (Levels 61–75)
- **15 Gameplay Twist Rules:** `no_letter`, `min_length`, `max_length`, `exact_length`, `min_vowels`, `max_vowels`, `must_contain`, `starts_with`, `ends_with`, `no_repeat_letters`, `double_letter`, `downward_only`, `rightward_only`, `no_diagonal`, `start_on_edge` (plus multi-rule combos and animated `RuleDemo` steppers).
- **Offline Daily Challenge:** Deterministic daily puzzle (FNV-1a + weekday difficulty), local streak tracking, coin rewards, monthly history calendar, midnight rollover, and clock-rollback protection.
- **Strict Offline Dictionary:** `53,929` WordNet-verified 3–8 letter words (`0` fallback entries) with commonness ranking, background-isolate Trie loading, and `<1ms` indexed meanings (`assets/dictionary/meanings.twd`).
- **Light & Dark Themes & Accessibility:** Warm cream/coral Light theme and crisp slate Dark theme (`TwistColors` + `AppIcons`, zero emojis), offline TTS voice reading (`flutter_tts`), synthesized 64s looping BGM & WAV SFX, and reduced-motion support.
- **Helpers & Flow:** Tap/drag selection (tap first tile to clear, last tile to backtrack), live word validity indicator, planted-aware letter-by-letter Hint (`3` free per level/daily + optional Google AdMob rewarded-ad `+3` refills up to `3` times per attempt), unstruck-only Shuffle, Undo (`3`/level), dead-end solver with "No Way Forward" modal, Meaning Card, searchable/filterable Word Collection, and schema v5 persistence.
- **Offline-First + Opt-In Rewarded Ads:** Everything works offline except watching an optional rewarded ad for extra hints (powered by `google_mobile_ads` + Google UMP consent; no Firebase, no analytics, no banners/interstitials).

---

## Running & Testing

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

---

## Architecture Overview

```text
lib/
  main.dart                 # Portrait lock, SharedPreferences & ProviderScope bootstrap
  app/                      # TwistWordApp, GoRouter routes & ShellRoute bottom nav
  core/
    theme/                  # TwistColors, AppIcons, AppTheme, AppSpacing, AppRadius, AppMotion
    ads/                    # AdConfig, RewardedAdService, UmpConsentService, NetworkStatusService, HintAdController
    dictionary/             # DefinitionRepository (TWDF v1 block-compressed WordNet store)
    storage/                # Versioned v5 JSON repositories (Settings, Progress, GameSave, Daily)
    audio/                  # AudioService (SFX + 64s BGM) & TtsService
    haptics/                # HapticsService
    utils/                  # SeededRandom (mulberry32)
  features/
    splash/                 # Isolate dictionary + definitions + levels loader
    onboarding/             # 3-page interactive tutorial
    home/                   # ProgressNotifier & HomeScreen
    level_select/           # Lazy sliver 5-chapter, 75-level grid with boss badges
    rule_intro/             # Animated RuleDemo + multi-rule RuleIntroModal stepper
    daily/                  # DailyPuzzleGenerator, DailyNotifier, DailyChallengeScreen
    gameplay/
      models/               # Pure-Dart immutable models (Tile, Board, PlantedWord, LevelDef, GameSnapshot)
      engine/               # Pure-Dart engine (Dictionary, Rules, Scoring, Solver, BoardGenerator, GameEngine)
      controller/           # Riverpod GameController + GameAssets
      widgets/              # GameBoardWidget, GameHeaderBar, WordPreviewBar, GameActionRow, MeaningCardSlot, NoWayForwardModal
      screens/              # Non-scrolling GameScreen
    pause/                  # PauseModal (campaign & daily variants)
    level_complete/         # LevelCompleteScreen (campaign & daily variants)
    level_failed/           # LevelFailedScreen (campaign & daily variants)
    settings/               # SettingsNotifier & SettingsScreen
    collection/             # Searchable, sortable, filterable Word Collection
  shared/widgets/           # Reusable design-system widgets
```

---

## How to Add a New Rule

1. Subclass `LevelRule` in `lib/features/gameplay/engine/rules.dart` and implement `introKey`, `isWordAllowed`/`canExtend`/`isTileRestricted`.
2. Register its `id` and factory in `RuleRegistry._factories` and handle any contradiction checks in `RuleSet.isSatisfiable()`.
3. Add its `RuleDemoSpec` branch in `lib/features/rule_intro/rule_demo.dart`.
4. Add unit and demo tests in `test/features/gameplay/rules_test.dart` and `test/features/rule_intro/rule_intro_modal_test.dart`.

## How to Add a Level

1. Add a `LevelDef` entry in `tool/generate_levels.py` (or `assets/levels/levels.json`) with sequential `id`, `chapter`, `rules`, `goal`, and `seed` (`1000 + id * 7919`).
2. Run `flutter test test/features/gameplay/levels_test.dart test/features/gameplay/balance_simulation_test.dart`.

---

## Asset Build Tools

- `tool/build_dictionary.py` + `tool/blocklist.txt` -> builds `assets/dictionary/words.txt` (53,929 WordNet-verified words with commonness flags), `assets/dictionary/meanings.twd`, `docs/removed_words.txt`, and `docs/dictionary_coverage.md`.
- `tool/generate_levels.py` -> generates the 75-level campaign in `assets/levels/levels.json`.
- `tool/generate_audio.py` -> synthesizes `assets/audio/*.wav`.
- `tool/generate_icon.py` -> generates `android/app/src/main/res/mipmap-*/ic_launcher.png`.
- `tool/build_legal.dart` -> builds `assets/legal/` and `legal-site/` (GitHub Pages + `app-ads.txt`) from `legal/legal_config.json`, `legal/privacy_policy.md`, and `legal/terms_of_service.md`.
- `tool/build_rule_demos.dart` -> builds `assets/rule_demos/demos.json` (curated common-word `RuleDemo` layouts with zero orphan tiles).

---

## Legal & AdMob Setup

- See [docs/ADMOB_SETUP.md](docs/ADMOB_SETUP.md) for AdMob, UMP consent, `ADMOB_APP_ID` / `ADMOB_REWARDED_ANDROID` build flags, and Google Play Console setup.
- **Note:** The Privacy Policy and Terms of Service templates in `legal/` are provided for convenience and are **not legal advice**; please have them reviewed before publishing.
