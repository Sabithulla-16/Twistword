# TwistWord

**Words. Rules. Twists.**

TwistWord is an offline-first, single-player Android word-puzzle game built with **Flutter + Dart**. Every level introduces a special rule (or rule combination) that changes how players form words on a 6×6 letter grid with gravity, tile refills, and deterministic seeded boards.

---

## Features

- **30 Hand-Crafted Levels across 3 Chapters:**
  - Chapter 1: *Word Beginnings* (Levels 1–10)
  - Chapter 2: *Twist Tinkerer* (Levels 11–20)
  - Chapter 3: *Rule Benders* (Levels 21–30)
- **7 Gameplay Twist Rules:** `no_letter`, `min_length`, `exact_length`, `downward_only`, `no_diagonal`, `min_vowels`, `must_contain` (plus multi-rule combos).
- **Offline-First:** Bundled 80,240-word dictionary loaded into a 26-way Trie in a background isolate, WordNet-backed offline meanings (`assets/dictionary/meanings.twd`), local `shared_preferences` versioned v2 JSON persistence, offline Fredoka & Varela Round fonts, synthesized 64s looping BGM & WAV SFX, and offline TTS voice reading (`flutter_tts`).
- **Light & Dark Themes:** Warm cream/coral Light theme and crisp slate Dark theme sharing identical layout tokens (`TwistColors` `ThemeExtension`).
- **Helpers & Flow:** Tap or drag selection with backtracking and live word validity indicator, letter-by-letter Hint (5/level), Shuffle, Undo (capped at 3 with deterministic RNG restore), moves-used Star Rules, Meaning Card, searchable/filterable Word Collection, Pause/Resume/Autosave, and Rule Intro modals.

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
    theme/                  # TwistColors, AppTheme, AppSpacing, AppRadius, AppMotion, AppTextStyles
    storage/                # Versioned JSON repositories (Settings, Progress, GameSave)
    audio/                  # AudioService (SFX + BGM)
    haptics/                # HapticsService
    utils/                  # SeededRandom (mulberry32)
  features/
    splash/                 # Isolate dictionary + levels loader
    onboarding/             # 3-page interactive tutorial
    home/                   # ProgressNotifier & HomeScreen
    level_select/           # 3-chapter, 30-level grid
    rule_intro/             # Reusable RuleIntroModal
    gameplay/
      models/               # Pure-Dart immutable models (Tile, Board, LevelDef, Goal, GameSnapshot)
      engine/               # Pure-Dart engine (Dictionary, Rules, Scoring, Solver, Physics, GameEngine)
      controller/           # Riverpod GameController + GameAssets
      widgets/              # GameBoardWidget, GameHeaderBar, WordPreviewBar, GameActionRow
      screens/              # Non-scrolling GameScreen
    pause/                  # PauseModal
    level_complete/         # LevelCompleteScreen
    level_failed/           # LevelFailedScreen
    settings/               # SettingsNotifier & SettingsScreen
    collection/             # Word Collection (Coming Soon with live count)
  shared/widgets/           # Reusable design-system widgets
```

---

## How to Add a New Rule

1. Subclass `LevelRule` in `lib/features/gameplay/engine/rules.dart`.
2. Register its `id` and factory in `RuleRegistry._factories`.
3. Add unit tests in `test/features/gameplay/rules_test.dart`.

## How to Add a Level

1. Append a `LevelDef` JSON entry to `assets/levels/levels.json` with sequential `id`, `chapter`, `rules`, `goal`, `maxMoves`, and `seed` (`1000 + id * 7919`).
2. Run `flutter test test/features/gameplay/levels_test.dart test/features/gameplay/balance_simulation_test.dart`.

---

## Asset Build Tools

- `tool/build_dictionary.py` + `tool/blocklist.txt` → builds `assets/dictionary/words.txt` (filtered 3–8 letter ENABLE word list).
- `tool/generate_audio.py` → synthesizes `assets/audio/*.wav`.
- `tool/generate_icon.py` → generates `android/app/src/main/res/mipmap-*/ic_launcher.png`.
