<p align="center">
  <img src="TwistWord%20Twisting%20Tile%20Logo.png" alt="TwistWord Logo" width="280" />
</p>

<h1 align="center">TwistWord</h1>

<p align="center">
  <strong>Words. Rules. Twists.</strong>
</p>

<p align="center">
  An offline-first, single-player Android word-puzzle game built with <strong>Flutter + Dart</strong>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-Android-02569B?logo=flutter&logoColor=white" alt="Flutter Android" />
  <img src="https://img.shields.io/badge/Dart-Pure%20Engine-0175C2?logo=dart&logoColor=white" alt="Dart Pure Engine" />
  <img src="https://img.shields.io/badge/Offline--First-53%2C929%20Words-2E7D32" alt="Offline-First Dictionary" />
  <img src="https://img.shields.io/badge/Levels-75%20%2F%205%20Chapters-E05A47" alt="75 Levels" />
</p>

---

## About

**TwistWord** puts a tactical spin on classic word-grid puzzles. Every level plants its required words directly into a deterministic **6×6 letter grid** — and when you form a word, used letters stay **struck out in place** (no gravity, no refill). Every move permanently reshapes the paths that remain, turning each board into a crisp, solvable constraint puzzle.

- **100% Offline Gameplay:** Dictionary, word meanings, collection, daily challenges, themes, audio, and text-to-speech all run locally on the device.
- **No Accounts, No Analytics, No Banners:** Only optional, user-initiated rewarded ads (via Google AdMob + UMP consent) for extra helper refills.

---

## Features

- **75 Hand-Crafted Levels across 5 Chapters** (with Boss Levels every 15th):
  - Chapter 1: *Word Beginnings* (Levels 1–15)
  - Chapter 2: *Twist Tinkerer* (Levels 16–30)
  - Chapter 3: *Rule Benders* (Levels 31–45)
  - Chapter 4: *Mind Mazes* (Levels 46–60)
  - Chapter 5: *Twist Masters* (Levels 61–75)
- **15 Gameplay Twist Rules** (including multi-rule combos & animated `RuleDemo` steppers):
  `no_letter`, `min_length`, `max_length`, `exact_length`, `min_vowels`, `max_vowels`, `must_contain`, `starts_with`, `ends_with`, `no_repeat_letters`, `double_letter`, `downward_only`, `rightward_only`, `no_diagonal`, `start_on_edge`
- **Offline Daily Challenge:** Deterministic daily puzzle (FNV-1a hash + weekday difficulty), local streak tracking, coin rewards, monthly history calendar, midnight rollover, and clock-rollback protection.
- **Strict Offline Dictionary & Meanings:** `53,929` WordNet-verified 3–8 letter words loaded into a Trie in a background isolate, paired with `<1ms` indexed definitions (`assets/dictionary/meanings.twd`).
- **Store & Live Themes:** Coin-powered Store tab with unlockable themes, clickable Coins chip, and in-game Hint / Shuffle refill modals (buy with coins or watch an optional rewarded ad).
- **Helpers & Flow:** Tap-or-drag selection with backtracking, live validity feedback, planted-aware letter-by-letter Hints, unstruck-only Shuffle, Undo (`3`/level), dead-end solver with *No Way Forward* recovery, Meaning Card, and searchable/filterable Word Collection.
- **Accessibility & Polish:** Warm cream/coral Light theme and slate Dark theme (`TwistColors` + `AppIcons`), offline TTS voice reading (`flutter_tts`), synthesized 64s looping BGM & WAV SFX, haptic feedback, and reduced-motion support.

---

## How It Works

```mermaid
flowchart LR
  Splash["Splash Loader<br/>(Isolate Trie + TWDF + Levels)"] --> Home["Home / Daily / Level Select"]
  Home --> RuleIntro["Rule Intro Modal<br/>(Animated RuleDemo)"]
  RuleIntro --> Game["Game Screen<br/>(6x6 Grid, No Gravity/Refill)"]
  Game --> Intent["User Intent<br/>(select, submit, hint, shuffle, undo)"]
  Intent --> Engine["Pure-Dart GameEngine<br/>(Rules, Trie, Scoring, Solver)"]
  Engine --> State["Immutable GameSnapshot<br/>(Riverpod Controller)"]
  State --> Game
  State --> Persist["SharedPreferences<br/>(Versioned v5 JSON Repos)"]
```

### Core Mechanics

1. **Planted Deterministic Boards:** `BoardGenerator` uses a seeded PRNG (`mulberry32`) to place target words inside the 6×6 grid while satisfying all active `LevelRule` constraints.
2. **In-Place Strike-Out:** Submitting a valid word strikes out the used tiles in place instead of dropping new tiles in. Because the remaining graph shrinks, order of play matters.
3. **Pure-Dart Rules & Solver:** Every rule implements `LevelRule` (`isWordAllowed`, `canExtend`, `isTileRestricted`). A solver validates solvability, powers planted-aware hints, and detects dead ends (*No Way Forward*).
4. **Non-Blocking Startup:** During splash, the dictionary Trie, block-compressed definitions (`TWDF v1`), and level definitions load inside background isolates so the UI thread stays responsive.
5. **Versioned Local Persistence:** All progress, settings, active saves, daily history, coins, and collection entries persist locally behind repository interfaces using versioned v5 JSON.

---

## Architecture

TwistWord uses **pure Flutter widgets** (no game engine dependency like Flame), **Riverpod** (`Notifier` / `AsyncNotifier`) for state management, and **GoRouter** (`ShellRoute` for bottom navigation; modals as overlays).

```text
lib/
  main.dart                 # Portrait lock, SharedPreferences & ProviderScope bootstrap
  app/                      # TwistWordApp, GoRouter routes & ShellRoute bottom nav
  core/
    ads/                    # AdConfig, RewardedAdService, UmpConsentService, NetworkStatusService, HintAdController
    audio/                  # AudioService (WAV SFX + 64s looping BGM) & TtsService
    dictionary/             # DefinitionRepository (TWDF v1 block-compressed WordNet store)
    haptics/                # HapticsService
    storage/                # Versioned v5 JSON repositories (Settings, Progress, GameSave, Daily)
    theme/                  # TwistColors, AppIcons, AppTheme, AppSpacing, AppRadius, AppMotion
    utils/                  # SeededRandom (mulberry32)
  features/
    splash/                 # Background-isolate dictionary, definitions & levels loader
    onboarding/             # 3-page interactive tutorial
    home/                   # ProgressNotifier & HomeScreen
    level_select/           # Lazy sliver 5-chapter, 75-level grid with boss badges
    rule_intro/             # Animated RuleDemo + multi-rule RuleIntroModal stepper
    daily/                  # DailyPuzzleGenerator, DailyNotifier, DailyChallengeScreen
    store/                  # Store tab, themes & coin economy
    gameplay/
      models/               # Pure-Dart immutable models (Tile, Board, PlantedWord, LevelDef, GameSnapshot)
      engine/               # Pure-Dart engine (Dictionary, Rules, Scoring, Solver, BoardGenerator, GameEngine)
      controller/           # Riverpod GameController + GameAssets
      widgets/              # GameBoardWidget, GameHeaderBar, WordPreviewBar, GameActionRow, MeaningCardSlot, NoWayForwardModal
      screens/              # Non-scrolling adaptive GameScreen
    pause/                  # PauseModal (campaign & daily variants)
    level_complete/         # LevelCompleteScreen (campaign & daily variants)
    level_failed/           # LevelFailedScreen (campaign & daily variants)
    settings/               # SettingsNotifier, SettingsScreen & offline LegalDocumentModal
    collection/             # Searchable, sortable, filterable Word Collection
  shared/widgets/           # Reusable design-system widgets
```

### Engineering Principles

- **`features/gameplay/engine/` and `models/` are pure Dart** (zero `package:flutter` imports) — fully unit-testable and isolate-safe.
- **Immutable state** throughout; UI only renders engine snapshots and dispatches intents.
- **Repository boundary:** UI never accesses `SharedPreferences` directly; corrupted save data gracefully falls back to defaults.
- **Adaptive non-scrolling gameplay layout:** Tile sizes are computed dynamically via `LayoutBuilder` to fit across portrait Android viewports.

---

## Getting Started

### Prerequisites

- Flutter (latest stable) & Dart SDK
- Android SDK / Emulator or physical Android device

### Run & Verify

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

### Build Release APK

```bash
flutter build apk --release
```

---

## Extending the Game

### Adding a New Rule

1. Subclass `LevelRule` in `lib/features/gameplay/engine/rules.dart` and implement `introKey`, `isWordAllowed` / `canExtend` / `isTileRestricted`.
2. Register its `id` and factory in `RuleRegistry._factories` and handle contradiction checks in `RuleSet.isSatisfiable()`.
3. Add its `RuleDemoSpec` branch in `lib/features/rule_intro/rule_demo.dart`.
4. Add unit and demo tests in `test/features/gameplay/rules_test.dart` and `test/features/rule_intro/rule_intro_modal_test.dart`.

### Adding a Level

1. Add a `LevelDef` entry in `tool/generate_levels.py` (or `assets/levels/levels.json`) with sequential `id`, `chapter`, `rules`, `goal`, and `seed` (`1000 + id * 7919`).
2. Run:
   ```bash
   flutter test test/features/gameplay/levels_test.dart test/features/gameplay/balance_simulation_test.dart
   ```

### Asset Build Tools

| Tool | Output |
|---|---|
| `tool/build_dictionary.py` + `tool/blocklist.txt` | `assets/dictionary/words.txt`, `assets/dictionary/meanings.twd`, `docs/removed_words.txt`, `docs/dictionary_coverage.md` |
| `tool/generate_levels.py` | 75-level campaign in `assets/levels/levels.json` |
| `tool/generate_audio.py` | Synthesized SFX & BGM in `assets/audio/*.wav` |
| `tool/generate_icon.py` | Android launcher icons in `android/app/src/main/res/mipmap-*/ic_launcher.png` |
| `tool/build_rule_demos.dart` | Curated `RuleDemo` layouts in `assets/rule_demos/demos.json` |
| `tool/build_legal.dart` | Offline in-app `assets/legal/` markdown assets (and local static site output) |

---

## Legal & AdMob

- Live hosted legal pages are served separately from [`Sabithulla-16.github.io`](https://github.com/Sabithulla-16/Sabithulla-16.github.io) (excluded from this repository via `.gitignore` to avoid duplicating the static site):
  - [Privacy Policy](https://sabithulla-16.github.io/twistword/privacy-policy/)
  - [Terms of Service](https://sabithulla-16.github.io/twistword/terms/)
- Offline copies of the legal documents remain bundled in `assets/legal/` for the in-app **Settings → Legal** viewer.
- See [docs/ADMOB_SETUP.md](docs/ADMOB_SETUP.md) for AdMob, UMP consent, `ADMOB_APP_ID` / `ADMOB_REWARDED_ANDROID` build flags, and Google Play Console setup.
