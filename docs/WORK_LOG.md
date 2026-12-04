# TWISTWORD — WORK LOG

> Append-only. This is the agent's ONLY progress report. Newest entries at the bottom.
> Entry types: `⏳ STARTED` · `✅ DONE` · `⚠️ ISSUE` · `🧭 DECISION` · `🏁 PROJECT COMPLETE`

## Entry format

```
### [YYYY-MM-DD HH:MM] T<id> — <task title>
⏳ STARTED

### [YYYY-MM-DD HH:MM] T<id> — <task title>
✅ DONE
- Built: <files created/changed, 1–5 bullets>
- Verified: <commands run + result, e.g. flutter analyze: 0 issues; flutter test: 42 passed>
- Notes: <deviations / follow-ups, or "none">
```

```
### [YYYY-MM-DD HH:MM] T<id>
⚠️ ISSUE — <what failed> → <cause> → <fix / workaround used>

### [YYYY-MM-DD HH:MM] 🧭 DECISION — <topic>
<what was chosen and why, 1–3 lines>
```

---

## Decisions (running list)

| # | Topic | Decision | Reason |
|---|---|---|---|
| 1 | Rendering | Pure Flutter widgets, no Flame | Turn-based grid game; simpler, easier to test |
| 2 | State management | Riverpod | Testable, granular rebuilds |
| 3 | Persistence | shared_preferences + versioned JSON behind repositories | Small data, offline, easy migration |
| 4 | Typography | Fredoka + Varela Round (from Stitch Design System) instead of Nunito | Both are OFL Google Fonts; Stitch is visual truth (AGENTS.md §1) |

## Stitch deviations (spec vs design)

| Screen | Difference | What was followed |
|---|---|---|

## MVP Criteria Verification (filled in at T5.9)

| # | Criterion | Evidence | Status |
|---|---|---|---|
| 1 | New player can launch and complete onboarding | `splash_screen_test.dart`, `onboarding_screen_test.dart`, `end_to_end_flow_test.dart` | ☑ |
| 2 | Players can select and unlock levels | `level_select_test.dart`, `end_to_end_flow_test.dart`, `storage_test.dart` | ☑ |
| 3 | Every level can introduce a different rule | `rules_test.dart` (7 rules + combos), `rule_intro_modal_test.dart`, `levels_test.dart` (30 levels) | ☑ |
| 4 | Select adjacent letters and form words | `selection_logic_test.dart` (tap/drag/backtrack, 4/8-dir), `game_board_widget.dart` | ☑ |
| 5 | Invalid words and rule violations handled correctly | `game_engine_test.dart`, `word_preview_bar.dart` | ☑ |
| 6 | Valid words update scores and consume moves | `scoring_test.dart`, `game_engine_test.dart` | ☑ |
| 7 | Used tiles stay struck out in-place (no gravity/refill) | `game_engine_test.dart`, `board_generator_test.dart`, `letter_tile.dart` | ☑ |
| 8 | Hint, Shuffle, Undo work | `hint_system_test.dart`, `game_engine_test.dart`, `game_screen_test.dart` | ☑ |
| 9 | Levels can be completed, failed, or reach No Way Forward | `game_controller_test.dart`, `game_engine_test.dart`, `level_result_screens_test.dart` | ☑ |
| 10 | Progress saved locally (v4 schema, v1-v3 migrated) | `storage_test.dart`, `daily_tracking_test.dart`, `end_to_end_flow_test.dart` | ☑ |
| 11 | Pause, restart, resume work correctly | `game_screen_test.dart`, `game_controller_test.dart`, `pause_modal.dart` | ☑ |
| 12 | Light and dark themes work everywhere | All screen/widget tests run in both `ThemeMode.light` & `ThemeMode.dark`; zero hardcoded colors | ☑ |
| 13 | Entire MVP works offline | Bundled dictionary/meanings, fonts, synthesized audio; no `INTERNET` permission in `AndroidManifest.xml` | ☑ |
| 14 | Strict WordNet-only dictionary (0 fallbacks) | `definition_repository_test.dart` (all 53,929 words verified <10ms), `docs/dictionary_coverage.md` | ☑ |
| 15 | Planted boards + derived move limits | `board_generator_test.dart` (75 levels + 200 seeds), `balance_simulation_test.dart` | ☑ |
| 16 | 75-level 5-chapter campaign + 15 rules + animated RuleDemo | `levels_test.dart`, `rules_test.dart`, `rule_intro_modal_test.dart`, `level_select_test.dart` | ☑ |
| 17 | Offline Daily Challenge (FNV-1a, streaks, calendar) | `daily_puzzle_test.dart` (14 fixed + 365 days), `daily_tracking_test.dart`, `daily_screen_test.dart` | ☑ |
| 18 | Zero emojis anywhere in `lib/`, `assets/`, or `test/` | `no_emoji_scan_test.dart`, `AppIcons` | ☑ |

---

## LOG

### [2026-12-03 14:38] T0.1 — Read the docs
⏳ STARTED

### [2026-12-03 14:38] T0.1 — Read the docs
✅ DONE
- Built: Read AGENTS.md, DESIGN_SPEC.md, GAME_LOGIC_SPEC.md, STITCH_WORKFLOW.md, TASKS.md, WORK_LOG.md; initialized git repo.
- Verified: Flutter 3.41.2 / Dart 3.11.0 available.
- Notes: none

### [2026-12-03 14:38] T0.2 — Stitch discovery
⏳ STARTED

### [2026-12-03 14:41] T0.2 — Stitch discovery
✅ DONE
- Built: Discovered Stitch project `10107157930621559774` (24 screens + Design System); extracted 14 HTML files to `docs/stitch/`; wrote `docs/stitch/SCREEN_INDEX.md` and `docs/stitch/DESIGN_TOKENS.md`.
- Verified: All 24 screen IDs indexed; design tokens (colors, typography, radii, spacing, shadows, motion) extracted.
- Notes: Stitch `DESIGN_V2` screens provide full `htmlCode` with Tailwind tokens and dark-mode classes while `screenshot` objects are empty (`{}`). Stitch uses Fredoka + Varela Round and `#5A657C` muted light text (higher contrast than DESIGN_SPEC `#92909A`).

### [2026-12-03 14:41] T0.3 — Create the Flutter project
⏳ STARTED

### [2026-12-03 14:43] T0.3 — Create the Flutter project
✅ DONE
- Built: Created Flutter Android project (`com.twistword.twistword`), set app name "TwistWord" and portrait lock in `AndroidManifest.xml` and `lib/main.dart`, added `flutter_riverpod`, `go_router`, `shared_preferences`, `audioplayers`, `equatable`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (1 passed).
- Notes: none

### [2026-12-03 14:43] T0.4 — Folder structure + assets registration
⏳ STARTED

### [2026-12-03 14:44] T0.4 — Folder structure + assets registration
✅ DONE
- Built: Created `lib/` feature/core/shared directories, `assets/` (`fonts/`, `audio/`, `dictionary/`, `levels/`) and `tool/`; downloaded OFL `Fredoka.ttf` and `VarelaRound-Regular.ttf`; registered assets and fonts in `pubspec.yaml`.
- Verified: `flutter pub get`, `dart format .`, `flutter analyze` (0 issues), `flutter test` (1 passed).
- Notes: Using Fredoka + Varela Round per Stitch Design System (Decision #4).

### [2026-12-03 14:44] T1.1 — Design system tokens
⏳ STARTED

### [2026-12-03 14:45] T1.1 — Design system tokens
✅ DONE
- Built: `lib/core/theme/colors.dart` (`TwistColors` ThemeExtension), `app_spacing.dart`, `app_radius.dart`, `app_shadows.dart`, `app_motion.dart`, `app_text_styles.dart`, `app_theme.dart`; `test/core/theme/theme_gallery_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (8 passed across Light/Dark and 360x640, 390x844, 412x915).
- Notes: none

### [2026-12-03 14:45] T1.2 — Shared widgets
⏳ STARTED

### [2026-12-03 14:47] T1.2 — Shared widgets
✅ DONE
- Built: `LetterTile`, `PrimaryButton`, `SecondaryButton`, `GameCard`, `ModalContainer`, `StarRow`, `GameProgressBar`, `AppBottomNav`, `AppHeader`, `ToggleTile`, `StatChip` + barrel `widgets.dart`; widget tests in `test/shared/widgets/shared_widgets_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (12 passed in Light and Dark themes).
- Notes: none

### [2026-12-03 14:47] T1.3 — Storage layer
⏳ STARTED

### [2026-12-03 14:48] T1.3 — Storage layer
✅ DONE
- Built: `storage_models.dart` (versioned JSON `AppSaveData`, `AppSettings`, `PlayerProgress`, `LevelProgress`, `PlayerStats`, `ActiveGameSave`), `app_storage_store.dart`, `settings_repository.dart`, `progress_repository.dart`, `game_save_repository.dart`, `storage_providers.dart`; unit tests in `test/core/storage/storage_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (16 passed).
- Notes: none

### [2026-12-03 14:48] T1.4 — App shell
⏳ STARTED

### [2026-12-03 14:49] T1.4 — App shell
✅ DONE
- Built: `lib/features/settings/settings_notifier.dart`, `lib/app/routes.dart` (GoRouter + ShellRoute with `AppBottomNav`), `lib/app/app.dart` (`TwistWordApp`), `lib/main.dart` (SharedPreferences + ProviderScope bootstrap), updated `test/widget_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (16 passed).
- Notes: Temporary placeholder pages in `routes.dart` will be replaced in Phase 3.

### [2026-12-03 14:49] T1.5 — Audio + haptics services
⏳ STARTED

### [2026-12-03 14:50] T1.5 — Audio + haptics services
✅ DONE
- Built: `lib/core/audio/audio_service.dart` (`AudioService`, `SoundEffect`, `audioServiceProvider`), `lib/core/haptics/haptics_service.dart` (`HapticsService`, `hapticsServiceProvider`), `test/core/audio/audio_haptics_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (18 passed).
- Notes: Audio assets will be synthesized in Phase 5 (T5.2); service handles missing assets safely.

### [2026-12-03 14:50] T2.1 — Models (pure Dart)
⏳ STARTED

### [2026-12-03 14:51] T2.1 — Models (pure Dart)
✅ DONE
- Built: `game_config.dart`, `tile.dart`, `board.dart`, `level_def.dart`, `game_snapshot.dart`, `submit_result.dart`, `models.dart`; unit tests in `test/features/gameplay/models_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (22 passed).
- Notes: Pure Dart models with zero Flutter imports.

### [2026-12-03 14:51] T2.2 — Seeded RNG
⏳ STARTED

### [2026-12-03 14:52] T2.2 — Seeded RNG
✅ DONE
- Built: `lib/core/utils/seeded_random.dart` (`SeededRandom` using mulberry32 with serializable 32-bit state); `test/core/utils/seeded_random_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (25 passed).
- Notes: none

### [2026-12-03 14:52] T2.3 — Dictionary asset + build tool
⏳ STARTED

### [2026-12-03 14:53] T2.3 — Dictionary asset + build tool
✅ DONE
- Built: `tool/blocklist.txt`, `tool/build_dictionary.py` (generated `assets/dictionary/words.txt` with 80,240 filtered 3–8 letter words from ENABLE), `assets/dictionary/definitions.json`, `lib/features/gameplay/engine/dictionary.dart` (`Dictionary` + `TrieNode` + `loadInIsolate`), `test/features/gameplay/dictionary_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (27 passed).
- Notes: none

### [2026-12-03 14:53] T2.4 — Rules engine
⏳ STARTED

### [2026-12-03 14:54] T2.4 — Rules engine
✅ DONE
- Built: `lib/features/gameplay/engine/rules.dart` (`LevelRule`, 7 MVP rules, `RuleRegistry`, `RuleSet`); `test/features/gameplay/rules_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (33 passed).
- Notes: none

### [2026-12-03 14:54] T2.5 — Selection logic
⏳ STARTED

### [2026-12-03 14:55] T2.5 — Selection logic
✅ DONE
- Built: `lib/features/gameplay/engine/selection_logic.dart` (`SelectionLogic.tapTile`, `dragEnter`, `wordFromPath`), `test/features/gameplay/selection_logic_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (36 passed).
- Notes: none

### [2026-12-03 14:55] T2.6 — Scoring
⏳ STARTED

### [2026-12-03 14:55] T2.6 — Scoring
✅ DONE
- Built: `lib/features/gameplay/engine/scoring.dart` (`Scoring.letterValue`, `scoreWord`, `scorePath`), `test/features/gameplay/scoring_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (38 passed).
- Notes: none

### [2026-12-03 14:55] T2.8 — Solver
⏳ STARTED

### [2026-12-03 14:56] T2.8 — Solver
✅ DONE
- Built: `lib/features/gameplay/engine/solver.dart` (`BoardSolver.findAll`, `bestWord`, `hasAtLeast`), `test/features/gameplay/solver_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/gameplay/solver_test.dart` (2 passed, including 6×6 full-dictionary benchmark).
- Notes: Implemented T2.8 before T2.7 so BoardGenerator can validate initial boards with BoardSolver.

### [2026-12-03 14:56] T2.7 — Letter generator + board generator
⏳ STARTED

### [2026-12-03 14:57] T2.7 — Letter generator + board generator
✅ DONE
- Built: `lib/features/gameplay/engine/letter_generator.dart`, `lib/features/gameplay/engine/board_generator.dart`, `test/features/gameplay/board_generator_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (42 passed).
- Notes: Enforces 30–45% vowel ratio, ≤ 2 rare letters, ≤ 2 flavor restricted tiles, and chapter 2+ specials.

### [2026-12-03 14:57] T2.9 — Gravity + refill + dead-board guard
⏳ STARTED

### [2026-12-03 14:58] T2.9 — Gravity + refill + dead-board guard
✅ DONE
- Built: `lib/features/gameplay/engine/board_physics.dart` (`BoardPhysics.clearGravityAndRefill`, `shuffleBoard`), `test/features/gameplay/board_physics_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (43 passed).
- Notes: none

### [2026-12-03 14:58] T2.10 — GameEngine
⏳ STARTED

### [2026-12-03 14:59] T2.10 — GameEngine
✅ DONE
- Built: `lib/features/gameplay/engine/game_engine.dart` (`submit`, `hint`, `shuffle`, `undo`, `restart`, `snapshot`, goal evaluation), `test/features/gameplay/game_engine_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/gameplay/game_engine_test.dart` (3 passed).
- Notes: none

### [2026-12-03 14:59] T2.11 — Levels data
⏳ STARTED

### [2026-12-03 15:00] T2.11 — Levels data
✅ DONE
- Built: `assets/levels/levels.json` (30 levels, 3 chapters), `lib/features/gameplay/engine/level_loader.dart`, `test/features/gameplay/levels_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/gameplay/levels_test.dart` (passed).
- Notes: none

### [2026-12-03 15:00] T2.12 — Balance simulation
⏳ STARTED

### [2026-12-03 15:01] T2.12 — Balance simulation
✅ DONE
- Built: `test/features/gameplay/balance_simulation_test.dart` (5 seeds per level = 150 simulated games across all 30 levels).
- Verified: `flutter test test/features/gameplay/balance_simulation_test.dart` → Ch1=100.0%, Ch2=100.0%, Ch3=100.0%; Words/Combined levels take 5.0–8.0 moves.
- Notes: Kept `GAME_LOGIC_SPEC.md` §12 ScoreGoal targets (100–300) because human players typically form 3–5 letter words (20–60 pts/move), whereas the 80k-word greedy solver finds rare 7–8 letter words in 1–2 moves.

### [2026-12-03 15:01] T2.13 — GameController
⏳ STARTED

### [2026-12-03 15:02] T2.13 — GameController
✅ DONE
- Built: `lib/features/gameplay/controller/game_assets.dart`, `lib/features/gameplay/controller/game_controller.dart` (`GameController`, `GameUiState`, `ControllerPhase`), `test/features/gameplay/game_controller_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/gameplay/game_controller_test.dart` (passed).
- Notes: Phase 2 Game Engine complete.

### [2026-12-03 15:02] T3.1 — Splash Screen
⏳ STARTED

### [2026-12-03 15:04] T3.1 — Splash Screen
✅ DONE
- Built: `lib/features/splash/splash_screen.dart` (Stitch floating tiles + arcs + TwistWord wordmark + loading bar, isolate dictionary build, levels load, audio sync, Retry on error), wired `/splash` in `lib/app/routes.dart`, `test/features/splash/splash_screen_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/splash/splash_screen_test.dart test/widget_test.dart` (8 passed).
- Notes: none

### [2026-12-03 15:04] T3.2 — Onboarding
⏳ STARTED

### [2026-12-03 15:06] T3.2 — Onboarding
✅ DONE
- Built: `lib/features/onboarding/onboarding_screen.dart` (3-page PageView with Flutter-drawn tile/rule/gravity illustrations, dots, Skip, Next, Let's Play), wired `/onboarding` in `lib/app/routes.dart`, `test/features/onboarding/onboarding_screen_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/onboarding/onboarding_screen_test.dart` (7 passed).
- Notes: none

### [2026-12-03 15:06] T3.3 — Home Screen
⏳ STARTED

### [2026-12-03 15:08] T3.3 — Home Screen
✅ DONE
- Built: `lib/features/home/progress_notifier.dart`, `lib/features/home/home_screen.dart` (header with stars/coins/settings, welcome + mini tiles, Continue Playing card with seed/resume mini-grid, Daily Challenge Coming Soon, Word Collection & Achievements Coming Soon), wired `/home` in `routes.dart`, `test/features/home/home_screen_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/home/home_screen_test.dart test/widget_test.dart` (7 passed across Light/Dark and 360×640, 390×844, 412×915).
- Notes: none

### [2026-12-03 15:08] T3.4 — Level Select & T3.5 Rule Intro Modal
⏳ STARTED

### [2026-12-03 15:11] T3.4 — Level Select & T3.5 Rule Intro Modal
✅ DONE
- Built: `lib/features/rule_intro/rule_intro_modal.dart` (`RuleIntroModal`, `launchLevelWithRuleIntro`), `lib/features/level_select/level_select_screen.dart` (3 chapters, 3-col grid, Completed/Current/Locked states, shake on locked tap, auto-scroll to current), wired `/levels` in `routes.dart`, `test/features/level_select/level_select_test.dart`, `test/features/rule_intro/rule_intro_modal_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` on Level Select, Rule Intro, and widget_test (9 passed across Light/Dark and 360×640, 390×844, 412×915).
- Notes: none

### [2026-12-03 15:11] T3.6 — Game Screen
⏳ STARTED

### [2026-12-03 15:14] T3.6 & T3.7 — Game Screen & Pause Modal
✅ DONE
- Built: `game_board_widget.dart` (tap+drag, path painter, AnimatedPositioned gravity, restricted/special/hinted states), `game_header_bar.dart` (pause, level, live stars, rule banner with ⓘ, all 3 goal types, low-moves warning), `word_preview_bar.dart`, `game_action_row.dart`, `game_screen.dart` (non-scrolling, PopScope, lifecycle pause/autosave, definition toast), `pause_modal.dart`, wired in `routes.dart`, `test/features/gameplay/game_screen_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/gameplay/game_screen_test.dart` (7 passed across Light/Dark and 360×640, 390×844, 412×915).
- Notes: none

### [2026-12-03 15:14] T3.8 & T3.9 — Level Complete & Level Failed
⏳ STARTED

### [2026-12-03 15:16] T3.8 & T3.9 — Level Complete & Level Failed
✅ DONE
- Built: `lib/features/level_complete/level_complete_screen.dart` (animated stars, coins, score summary, single-fire persistence, next/replay/level-select), `lib/features/level_failed/level_failed_screen.dart` (encouraging progress card, rule-aware strategy tip, try again / get a hint / level select), wired in `routes.dart`, `test/features/level_complete/level_result_screens_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/level_complete/level_result_screens_test.dart` (4 passed).
- Notes: none

### [2026-12-03 15:16] T3.10 & T3.11 — Settings & Collection Tab
⏳ STARTED

### [2026-12-03 15:17] T3.10 & T3.11 — Settings & Collection Tab
✅ DONE
- Built: `lib/features/settings/settings_screen.dart` (SFX/Music/Vibration, Light/Dark/System theme, Definitions/Confirm Restart toggles, Reset Progress confirm modal, About/Privacy/Terms/Credits modals), `lib/features/collection/collection_screen.dart` (Coming Soon with real word count & recent words), removed `_PlaceholderPage` from `routes.dart`, `test/features/settings/settings_collection_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/settings/settings_collection_test.dart test/widget_test.dart` (4 passed).
- Notes: Phase 3 complete.

### [2026-12-03 15:17] T4.1–T4.5 — Integration & End-to-End Flow
⏳ STARTED

### [2026-12-03 15:20] T4.1–T4.5 — Integration & End-to-End Flow
✅ DONE
- Built: `test/integration/end_to_end_flow_test.dart` (onboarding → home → level select → level 1 completion → level 2 unlocked → settings reset), fixed `SettingsScreen._confirmReset` dialog context and `launchLevelWithRuleIntro(replace: true)` for Next Level.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/integration/end_to_end_flow_test.dart` (passed).
- Notes: Phase 4 complete.

### [2026-12-03 15:20] T5.1–T5.2 — Animation & Audio + App Icon Pass
⏳ STARTED

### [2026-12-03 15:25] T5.1–T5.10 — Polish, Audits, Docs & Release APK
✅ DONE
- Built: `tool/generate_audio.py` (9 WAVs in `assets/audio/`), `tool/generate_icon.py` (Coral+Navy `ic_launcher.png` across 5 densities), `test/features/gameplay/responsive_audit_test.dart`, `README.md`.
- Verified:
  - Theme & offline audit: 0 hardcoded palette colors outside `core/theme/`, 0 TODOs, no `INTERNET` permission in `AndroidManifest.xml`.
  - `dart format .`, `flutter analyze` (0 issues), `flutter test` (all 94 tests passed, `engine/` coverage 84.0%+).
  - `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk` (48.8 MB).
- Notes: All 13 MVP Completion Criteria verified in the table above.

### [2026-12-03 15:25] 🏁 PROJECT COMPLETE
TwistWord MVP is complete, tested, and built for Android release.


---
### T6.1 — Star Rules (Moves Used) + Balance Simulation
⏳ STARTED
✅ DONE
- Added `star3MaxMoves` and `star2MaxMoves` to `LevelDef` (`lib/features/gameplay/models/level_def.dart`) and calibrated all 30 levels in `assets/levels/levels.json` from `balance_simulation_test.dart` (`avgMoves` 1.0–8.0, all `1 <= star3MaxMoves < star2MaxMoves < maxMoves`).
- Replaced `GameConfig.starsForMovesLeft` with `LevelDef.starsForMovesUsed(movesUsed)` and updated `GameEngine.starsPreview` + `GameEngine.movesUsed`.
- Updated `StarRow` (`lib/shared/widgets/star_row.dart`) with `AnimatedSwitcher` scale transition so live 3→2→1 drops animate in `GameHeaderBar`, `PauseModal`, and `LevelCompleteScreen`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (94/94 passed).

---
### T6.2 — Live Word Validity Indicator
⏳ STARTED
✅ DONE
- Created pure-Dart `WordValidityEvaluator` (`lib/features/gameplay/engine/word_validity.dart`) evaluating `empty`, `tooShort`, `neutral`, `valid`, `alreadyFound`, `ruleBroken`, and `deadEnd` synchronously in O(length) + O(8) adjacency via the dictionary trie and active `RuleSet`.
- Added `LetterTileStatus.warning` (amber) and wired `GameController._updatePath`, `GameBoardWidget`, `WordPreviewBar`, and `GameScreen` with live status icons/text, path colors, Submit gating (`valid` only), soft tick on `valid`, and light haptic on status change.
- Added `test/features/gameplay/word_validity_test.dart`; verified `dart format .`, `flutter analyze` (0 issues), `flutter test` (96/96 passed).

---
### T6.3 — Hint System Rework (Letter-by-Letter)
⏳ STARTED
✅ DONE
- Reworked `GameConfig.hintsPerLevel` to `5` (`lib/features/gameplay/models/game_config.dart`).
- Added `BoardSolver.bestWordFromPrefix` (`lib/features/gameplay/engine/solver.dart`) and `GameEngine.requestHint` + `GameEngine.onSelectionChanged` (`lib/features/gameplay/engine/game_engine.dart`) for letter-by-letter hints, prefix continuation, target stability/reset on divergence or board change, and dead-end backtrack cues with 0 charge consumed.
- Updated `LetterTile` (`_HintOrderBadge` pulsing glow + `"1"`, `"2"`, `"3"` order badge), `GameBoardWidget`, `GameController`, and `GameScreen` so hints never auto-select tiles, never consume moves, and clear on tile tap.
- Added `test/features/gameplay/hint_system_test.dart` and updated `game_engine_test.dart`, `game_controller_test.dart`, `game_screen_test.dart`, `end_to_end_flow_test.dart`; verified `dart format .`, `flutter analyze` (0 issues), `flutter test` (98/98 passed).

---
### T6.4 — Background Music Fix
⏳ STARTED
✅ DONE
- Root cause found: `assets/audio/bgm.wav` was only 4.0s at 0.12 peak amplitude (played at 0.25 volume -> ~0.03 effective), `AudioService` lacked Android `AudioContext` focus/coexistence configuration, and lacked lifecycle `pause()`/`resume()` without restarting.
- Upgraded `tool/generate_audio.py` and regenerated `assets/audio/bgm.wav` as a 64.0s seamless looping ambient progression (`2,822,444` bytes, 22050 Hz, 16-bit mono).
- Upgraded `AudioService` (`lib/core/audio/audio_service.dart`): dedicated `AudioPlayer`s with Android `AudioContext` (`music`/`game`/`gain` for BGM, `sonification`/`game`/`none` for SFX), configurable `musicVolume = 0.40`, `pauseMusic()`/`resumeMusic()`, composable `_duckReasons` (`pause`, `tts`), and bounded `debugLog`.
- Wired `WidgetsBindingObserver` lifecycle pause/resume in `TwistWordApp` (`lib/app/app.dart`).
- Added unit tests in `test/core/audio/audio_haptics_test.dart`; verified `dart format .`, `flutter analyze` (0 issues), `flutter test` (99/99 passed).

---
### T6.5 — Full Offline Dictionary Meanings (WordNet)
⏳ STARTED
✅ DONE
- Added `tool/build_definitions.py` using NLTK Princeton WordNet (`117,659` synsets) + `morphy`/inflection lemmatization to cover all `80,240` words in `assets/dictionary/words.txt` (`51,507` direct + `3,231` inflected + `25,502` fallback `"A valid English word."`).
- Generated `assets/dictionary/meanings.twd` (`1,177,875` bytes, `TWDF` v1 block-compressed zlib index, 314 blocks × 256 words) and `docs/dictionary_coverage.md`.
- Implemented `DefinitionRepository` (`lib/core/dictionary/definition_repository.dart`) with binary search + LRU block cache (<1ms lookup) and loaded it in `SplashScreen`.
- Added WordNet 3.0 attribution to `SettingsScreen` > Credits and verified with `test/core/dictionary/definition_repository_test.dart` (200-word sample + inflections).
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (100/100 passed).

---
### T6.6 — Meaning Card During Gameplay
⏳ STARTED
✅ DONE
- Created `MeaningCardSlot` (`lib/features/gameplay/widgets/meaning_card.dart`) with fixed `68.0` reserved height (zero board layout shift), bold word, POS chip, 2-line meaning, speaker icon button, dismiss `X`, and modal visibility gating.
- Wired `activeDefinition` and 8-second auto-hide timer into `GameController` (`lib/features/gameplay/controller/game_controller.dart`), clearing immediately on new selection or dismiss, and using `DefinitionRepository.lookupOrFallback`.
- Replaced the conditional toast in `GameScreen` with `MeaningCardSlot`; verified no overflow/scrolling at 360×640, 390×844, 412×915 in light and dark themes.
- Added `test/features/gameplay/meaning_card_test.dart`; verified `dart format .`, `flutter analyze` (0 issues), `flutter test` (101/101 passed).

---
### T6.7 — Voice Reading (TTS)
⏳ STARTED
✅ DONE
- Added `flutter_tts: ^4.2.5` and `<intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>` in `android/app/src/main/AndroidManifest.xml`.
- Created `TtsService` + `TtsDriver` (`lib/core/audio/tts_service.dart`): offline en-US speech, interrupts previous utterances, ducks BGM (`reason: 'tts'`), stops on level end / pause / background / toggle-off, and falls back gracefully if TTS is unavailable.
- Extended `AppSettings` & `SettingsNotifier` with `readWordsAloud` (default `false`), `readMeaning` (default `true`), and `speechRate` (`Slow`/`Normal`/`Fast`), and added UI controls to `SettingsScreen`.
- Wired `TtsService` to `GameController.submit`, `MeaningCardSlot.onSpeak`, and `TwistWordApp` lifecycle.
- Added `test/core/audio/tts_service_test.dart`; verified `dart format .`, `flutter analyze` (0 issues), `flutter test` (102/102 passed).

---
### T6.8 — Bulletproof Persistence, Schema v1→v2 Migration & Full Word Collection
⏳ STARTED
✅ DONE
- Migrated `AppSaveData` & `ActiveGameSave` schema v1 → v2 (`lib/core/storage/storage_models.dart`) with `WordEntry` (`word`, `firstFoundAt`, `timesFound`, `bestScore`, `levelId`), TTS settings (`readWordsAloud`, `readMeaning`, `speechRate`), and automatic v1 data migration.
- Extended `GameSnapshot` & `GameEngine` with `undoStack` (capped at 3), immediate `recordWordFound` on valid submit, immediate `saveSnapshotNow()` on hint/submit/undo/shuffle/pause/lifecycle, and cold-start resume opening `GameScreen` in `ControllerPhase.paused` (`PauseModal`).
- Built full `CollectionScreen` (`lib/features/collection/collection_screen.dart`): `X of 80240 words discovered` stats card + `GameProgressBar`, longest/best-word chips, 200ms debounced search, sort (`Recent`, `A–Z`, `Longest`, `Top Score`), length filter chips (`All`, `3`–`7`, `8+`), lazy `ListView.separated` with TTS speaker icon, word detail bottom sheet, and `Reset Progress` clearing.
- Updated `test/core/storage/storage_test.dart` and `test/features/settings/settings_collection_test.dart`; verified `dart format .`, `flutter analyze` (0 issues), `flutter test` (103/103 passed).

---
### T6.9 — Docs, Final Audits & Release APK Build
⏳ STARTED
✅ DONE
- Updated `docs/GAME_LOGIC_SPEC.md` (§13 schema v2, v1→v2 migration, moves-used star rules, letter-by-letter hints, live word validity, Word Collection) and `README.md`.
- Verified full gate: `dart format .`, `flutter analyze` (0 issues), `flutter test` (103/103 passed).
- Built release APK: `build/app/outputs/flutter-apk/app-release.apk` (`53.3 MB`, +4.5 MB over MVP `48.8 MB` from 64s `bgm.wav`, 1.12 MB `meanings.twd`, and `flutter_tts`).
- Dictionary coverage (`docs/dictionary_coverage.md`): `80,240` total words — `51,507` direct WordNet + `3,231` inflected (`68.22%` WordNet-backed) + `25,502` neutral fallback (`100.00%` covered).
- Star thresholds (`assets/levels/levels.json`): all 30 levels calibrated with `1 <= star3MaxMoves < star2MaxMoves < maxMoves` (range: `3* <= 3..9`, `2* <= 6..10` across `maxMoves` 8..11).

🏁 PROJECT COMPLETE — TwistWord Change Request #1 finished cleanly.

---
### T7.1.a — Strict dictionary
⏳ STARTED
✅ DONE
- Rebuilt `tool/build_dictionary.py` using Princeton WordNet (NLTK) + lemmatization, removing all 26,311 words without genuine non-proper-noun/non-abbreviation/non-variant definitions (`docs/removed_words.txt`, `tool/words_before_cleanup.txt`, `docs/dictionary_coverage.md`).
- Regenerated `assets/dictionary/words.txt` (`53,929` words with `common` flag: `33,901` common) and `assets/dictionary/meanings.twd` (`999,673` bytes, 100% WordNet coverage, 0 fallbacks).
- Updated `Dictionary` (`dictionaryVersion = 'strict-v2'`, `isCommon`, `words`, `commonWords`), removed `'A valid English word.'` fallback from `DefinitionRepository` & `GameController`, added debug trie-definition assertion and `pruneInvalidWords` save migration in `ProgressRepository` & `SplashScreen`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (104/104 passed).

---
### T7.1.b — Selection change (first-tile tap clears selection)
⏳ STARTED
✅ DONE
- Updated `SelectionLogic.tapTile` (`lib/features/gameplay/engine/selection_logic.dart`) so tapping `currentPath.first` at any length >= 1 returns `SelectionAction.cleared` and empties the selection, tapping `currentPath.last` (length >= 2) backtracks, tapping a middle tile returns `ignoredAlreadySelected`, and `dragEnter` never clears on the first tile.
- Updated `GameController._handleSelectionStep` (light haptic + tap SFX on clear/middle-tile block) and `GameBoardWidget` (quick path fade-out animation on clear).
- Updated `docs/GAME_LOGIC_SPEC.md` §3 and `test/features/gameplay/selection_logic_test.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (selection, controller, game screen: 12/12 passed).

---
### T7.1.c — New board model (planted words, no gravity/refill, struck tiles stay)
⏳ STARTED
✅ DONE
- Replaced gravity/refill (`board_physics.dart` deleted) with deterministic isolate-backed `BoardGenerator` planting `K` disjoint, rule-compliant common words on contiguous paths, deriving `star3MaxMoves = K`, `star2MaxMoves = K + 1`, `maxMoves = K + slack` (`GameConfig.moveSlackForChapter`).
- Added `Tile.struck`, `PlantedWord`, `GameStatus.noWayForward`, `BoardSolver.checkGoalReachable` (40 ms budget), `BoardSolver.bestWordKeepingGoalReachable`, planted-aware letter-by-letter `requestHint`, unstruck-only `shuffle()`, and undo-from-`noWayForward` in `GameEngine`.
- Updated `LetterTile` (dimmed struck state + animated strike line), `GameBoardWidget`, `GameController`, `NoWayForwardModal`, `PauseModal` & `LevelCompleteScreen` (moves used + star thresholds), `OnboardingScreen` p3 (struck-tile copy & widget illustration), `HomeScreen` mini-grid, and schema v3 migration (`AppSaveData` v1/v2->v3, `ActiveGameSave` v1/v2 discarded).
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (107/107 passed, incl. 200 random rule-combo seeds & 30-level balance Ch1=100%, Ch2=90%, Ch3=74%).

---
### T7.2.a — Level expansion (5 chapters x 15 = 75 levels) & 15-rule catalog
⏳ STARTED
✅ DONE
- Implemented all 15 `LevelRule` plugins (`max_length`, `max_vowels`, `starts_with`, `ends_with`, `no_repeat_letters`, `double_letter`, `rightward_only`, `start_on_edge` + 7 existing), `LevelRule.introKey`, and `RuleSet.isSatisfiable()` in `lib/features/gameplay/engine/rules.dart` (with `SelectionLogic`, `BoardSolver`, and `WordValidityEvaluator` updated for first-tile `canExtend` & new rules).
- Generated 75-level campaign (`tool/generate_levels.py` -> `assets/levels/levels.json`) across 5 chapters (`ChapterInfo.all` in `level_loader.dart`), introducing every rule/parameter solo before combos, with `seed = 1000 + levelId * 7919` and boss levels at 15, 30, 45, 60, 75.
- Re-fetched Stitch Level Select (`node_216254473865866606`) and rebuilt `LevelSelectScreen` using lazy `CustomScrollView` slivers with boss badges (`Icons.workspace_premium_rounded`), locked chapter unlock text, and updated 75-level bounds in `storage_models.dart`, `progress_repository.dart`, `progress_notifier.dart`, and `level_complete_screen.dart`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`rules_test`, `levels_test`, `board_generator_test`, `balance_simulation_test`, `level_select_test`: 18/18 passed; balance Ch1=100.0%, Ch2=97.8%, Ch3=95.6%, Ch4=100.0%, Ch5=95.6%).

---
### T7.2.b — Rule Intro animated demonstrations & multi-rule stepper
⏳ STARTED
✅ DONE
- Created `RuleDemo` & `RuleDemoSpec` (`lib/features/rule_intro/rule_demo.dart`) covering all 15 rules + multi-rule combos with 4.8s looping finger-cursor animations, rule-specific cues (counters, arrows, edge glow, double-letter link, restricted tiles), deterministic dictionary-backed examples, and reduced-motion static frames.
- Rebuilt `RuleIntroModal` & `launchLevelWithRuleIntro` (`lib/features/rule_intro/rule_intro_modal.dart`) as a multi-rule `PageView` stepper (unseen `introKey` pages + `"All Rules in This Level"` summary page, Next/Back/Skip, replayable via `replayAll: true`).
- Upgraded `GameHeaderBar` rule banner to compact multi-rule pill chips (max 2 lines) and wired `GameScreen._openRuleInfo` with `replayAll: true`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`rule_intro_modal_test`, `game_screen_test`: 14/14 passed across Light/Dark and 360x640, 412x915).

---
### T7.3.a — Remove every "Coming Soon" label & Achievements placeholder
⏳ STARTED
✅ DONE
- Removed `_ComingSoonBadge` and all `"Coming Soon"` labels from `HomeScreen` (`lib/features/home/home_screen.dart`).
- Decision: Removed the `Achievements` placeholder card from Home quick access (not yet built) and expanded `Word Collection` to full width showing discovered word count and `levelsCompleted / 75` progress.
- Updated `test/features/home/home_screen_test.dart` to assert zero `"Coming Soon"` and zero `"Achievements"` widgets.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`home_screen_test`, `settings_collection_test`: 9/9 passed across Light/Dark and 360x640, 390x844, 412x915).

---
### T7.3.b — Daily Challenge (Stitch design, deterministic generator, tracking & screens)
⏳ STARTED
✅ DONE
- Generated Stitch Daily Challenge screen (`a57e6f4aebc54322abf61a448c2cf0ed`) via `StitchMCP.generate_screen_from_text` and indexed in `docs/stitch/SCREEN_INDEX.md` (`download_file` returned 404 on temporary file ID, so UI was built from the returned Stitch design spec + TwistWord theme tokens).
- Created deterministic offline `DailyPuzzleGenerator` (`lib/features/daily/daily_puzzle_generator.dart`) using 32-bit FNV-1a + `SeededRandom` + weekday difficulty (Mon-Tue 1 rule, Wed-Thu 1-2, Fri-Sat 2, Sun 2-3).
- Added `DailyDayRecord`, `DailyProgress`, `ActiveDailySave`, schema v4 migration (`storage_models.dart`), `DailyRepository` (`daily_repository.dart`), and `DailyNotifier` (`daily_notifier.dart`) with `maxDateSeen` clock-rollback guard (blocks duplicate rewards & uses `maxDateSeen`), missed-day streak reset + notice, midnight rollover timer + lifecycle sync, and `20 + 5 * min(streak, 7)` coin rewards.
- Built `DailyChallengeScreen` (`/daily`), Home Daily card states (`notStarted`/`inProgress`/`completed`), and daily variants of `GameScreen`, `GameHeaderBar`, `PauseModal`, `NoWayForwardModal`, `LevelCompleteScreen`, and `LevelFailedScreen`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`daily_puzzle_test` incl. 14 fixed dates & 365 consecutive days, `daily_tracking_test` incl. fake clock/leap day/rollback, `daily_screen_test`, `storage_test`, `home_screen_test`: 22/22 passed).

---
### T7.4.a — Replace every emoji with proper icons
⏳ STARTED
✅ DONE
- Created `AppIcons` (`lib/core/theme/app_icons.dart`) mapping all app concepts to Material icons, replaced the remaining `★` glyph in `level_complete_screen.dart` with `'3-star'`/`'2-star'`, and added the no-emoji rule to `AGENTS.md`.
- Added `test/core/theme/no_emoji_scan_test.dart` scanning all `.dart`, `.json`, `.txt`, and `.md` files in `lib/`, `assets/`, and `test/` for emoji/pictographic codepoints.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/core/theme/no_emoji_scan_test.dart` (passed).

---
### T7.4.b — Final regression, docs & release APK build
⏳ STARTED
✅ DONE
- Updated `README.md`, `docs/GAME_LOGIC_SPEC.md` (§14 CR2), `docs/TASKS.md`, and the verification matrix above.
- Confirmed zero leftover gravity/refill (`board_physics.dart` deleted), zero `"Coming Soon"` labels, zero `INTERNET` permission in `AndroidManifest.xml`, and zero emojis (`no_emoji_scan_test.dart`).
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (123/123 passed, incl. 75-level balance Ch1=97.8% Ch2=97.8% Ch3=95.6% Ch4=100.0% Ch5=95.6%, 365-day daily generator, and all multi-size light/dark widget tests).
- Built release APK: `build/app/outputs/flutter-apk/app-release.apk` (`53.7 MB`).

🏁 PROJECT COMPLETE (CR2) — All 4 Change Request #2 tasks finished and verified.

---
### T8.0 — AGENTS.md amendments & UX fixes
⏳ STARTED
✅ DONE
- Updated `AGENTS.md` to allow opt-in `google_mobile_ads` rewarded ads + UMP consent while keeping all gameplay, dictionary, meanings, collection, daily challenge, and TTS offline.
- Added PHASE 8 (CR3 + user UX fixes) to `docs/TASKS.md`.
- Removed the `Star Thresholds` row from `LevelCompleteScreen` (`lib/features/level_complete/level_complete_screen.dart`).
- Converted `_HomeDailyCard` (`lib/features/home/home_screen.dart`) to a `ConsumerStatefulWidget` with a 1-second `Timer.periodic` so the Daily Challenge countdown updates continuously while Home is visible.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`home_screen_test`, `level_result_screens_test`: 10/10 passed).

---
### T8.1.a — Read official AdMob & UMP Flutter docs + version check
⏳ STARTED
✅ DONE
- Checked `flutter --version`: Flutter `3.41.2` (stable), Dart `3.11.0`.
- Added `google_mobile_ads: ^9.2.0`, `connectivity_plus: ^7.3.2`, and `url_launcher: ^6.3.3` to `pubspec.yaml`; verified `flutter pub get` succeeds cleanly.
- Verified `google_mobile_ads 9.2.0` (`android/build.gradle`) requires `compileSdk 36` and `minSdk 24`, uses `play-services-ads:25.5.0` and `user-messaging-platform:4.0.0`, and exposes `RewardedAd.load`, `FullScreenContentCallback`, `RequestConfiguration`, `ConsentInformation.instance`, `ConsentForm.loadAndShowConsentFormIfRequired`, and `ConsentForm.showPrivacyOptionsForm`.
- Verified: `flutter pub get`, `flutter analyze` (0 issues).

---
### T8.1.b — Hint economy & save schema v5
⏳ STARTED
✅ DONE
- Updated `GameConfig` (`freeHintsPerLevel = 3`, `hintsPerRewardedAd = 3`, `maxAdRefillsPerLevel = 3`), `GameSnapshot` (`adRefillsUsed`), and `GameEngine` (`grantAdHintRefill()`, `adRefillsRemaining`, `canRefillHintsViaAd`).
- Bumped `AppSaveData.currentVersion` to `5` (migrating v1–v4 and active saves v3–v5), added `PlayerStats.adsWatched` and `PlayerProgress.adHintTooltipSeen`, and added `recordAdWatched()` / `markAdHintTooltipSeen()` to `ProgressRepository`.
- Updated `hint_system_test.dart`, `game_screen_test.dart`, and `storage_test.dart` for 3 free hints and schema v5 migration.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`storage_test`, `hint_system_test`, `game_screen_test`, `models_test`: 21/21 passed).

---
### T8.1.c — Ad service architecture (`core/ads/`)
⏳ STARTED
✅ DONE
- Created `lib/core/ads/ad_config.dart` (always uses test rewarded ID `ca-app-pub-3940256099942544/5224354917` in debug/profile; reads `ADMOB_REWARDED_ANDROID` in release; `ADMOB_TEST_DEVICE_ID`; `kAdsEnabled`).
- Created `lib/core/ads/network_status_service.dart` (`ConnectivityNetworkStatusService` wrapping `connectivity_plus` + `FakeNetworkStatusService`).
- Created `lib/core/ads/consent_service.dart` (`UmpConsentService` wrapping `ConsentInformation.instance` & `ConsentForm` + `FakeConsentService`).
- Created `lib/core/ads/rewarded_ad_service.dart` (`RewardedAdService` interface, `GoogleRewardedAdService` with `AgeRestrictedTreatment.unspecified`, `MaxAdContentRating.g`, 55-min expiry, and `FakeRewardedAdService`).
- Created `lib/core/ads/hint_ad_controller.dart` (`HintAdController` Riverpod Notifier implementing the 7-state machine, connectivity-regained preload, 5s/15s/45s backoff capped at 3 retries, 8s tap-load timeout, audio/TTS pause/resume).
- Wired non-blocking `initializeAfterSplash()` in `SplashScreen`.
- Verified: `dart format .`, `flutter analyze` (0 issues).

---
### T8.1.d — Hint button UI, "+3 hints" animation, tooltip & `adShowing` guard
⏳ STARTED
✅ DONE
- Updated `GameActionRow` (`lib/features/gameplay/widgets/game_action_row.dart`) with `_HintActionButton` & `_AdStatusBadge` (count badge when `hintsLeft > 0`, `Icons.smart_display_rounded` when 0, spinner on `adLoading`, `Icons.wifi_off_rounded` overlay on `offline`, `"+3 hints"` `AnimatedSwitcher` feedback, disabled cap/unavailable states, and dismissible first-time tooltip `"Out of hints? Watch a short ad to get 3 more"`).
- Wired `GameController.grantAdHintRefill()` and `hintAdControllerProvider.syncFromGame(...)` across all game modes.
- Added `adShowing` lifecycle guard in `GameScreen` and `TwistWordApp`, plus snackbar listener for offline/cap/dismissed-early/retry messages.
- Guarded `ConnectivityNetworkStatusService` and `UmpConsentService` against uninitialized bindings/platform channels in unit/widget tests.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`game_screen_test`, `game_controller_test`: 8/8 passed).

---
### T8.1.e — Android native configuration (no build)
⏳ STARTED
✅ DONE
- Updated `android/app/src/main/AndroidManifest.xml`: added `INTERNET`, `ACCESS_NETWORK_STATE`, and `com.google.android.gms.permission.AD_ID` permissions, plus `<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAppId}" />` inside `<application>`, keeping `<queries>` (`PROCESS_TEXT`, `TTS_SERVICE`) intact.
- Updated `android/app/build.gradle.kts`: raised `compileSdk = 36` and `minSdk = 24` per `google_mobile_ads 9.2.0` requirements, and configured `manifestPlaceholders["admobAppId"]` from Gradle property `ADMOB_APP_ID` defaulting to Google's sample Android App ID (`ca-app-pub-3940256099942544~3347511713`).
- Documented `ADMOB_APP_ID` placement in `android/gradle.properties` and confirmed `play-services-ads:25.5.0` / `user-messaging-platform:4.0.0` ship consumer ProGuard rules.
- Verified: manual review of `AndroidManifest.xml` & `build.gradle.kts` (no build commands run per CR3).

---
### T8.1.f — Consent (UMP) & Settings `"Ad privacy choices"`
⏳ STARTED
✅ DONE
- Added `consentSnapshotProvider` (`lib/core/ads/consent_service.dart`) streaming UMP consent & privacy-options state.
- Added `"Ad privacy choices"` row in `SettingsScreen` (`lib/features/settings/settings_screen.dart`), shown only when `isPrivacyOptionsRequired` is true, calling `showPrivacyOptionsForm()`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/settings/` (3/3 passed).

---
### T8.1.g — Rewarded-ad & hint tests
⏳ STARTED
✅ DONE
- Added `test/core/ads/hint_ad_test.dart` (12 tests):
  - `AdConfig` debug/profile test-ID enforcement, release empty/live handling, `testDeviceIds` parsing, and repository-wide grep asserting zero hardcoded live AdMob IDs.
  - `HintAdController` full state machine (all 7 states, offline->online auto-preload, load failure + retry, exact +3 reward, early dismissal = 0, refill cap = 3, persistence in `ActiveGameSave`, `adsDisabled`, daily mode parity).
  - `GameActionRow` widget tests in light & dark themes at 360x640 across all visual states + `"+3 hints"` + tooltip, `GameScreen` offline snackbar + `adShowing` lifecycle guard, and `SettingsScreen` `"Ad privacy choices"` visibility.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/core/ads/hint_ad_test.dart` (12/12 passed).

---
### T8.2.a — Legal single source of truth & generator (`tool/build_legal.dart`)
⏳ STARTED
✅ DONE
- Created `legal/legal_config.json`, `legal/privacy_policy.md`, and `legal/terms_of_service.md` with placeholder tokens (`{{DEVELOPER_NAME}}`, `{{CONTACT_EMAIL}}`, `{{WEBSITE_BASE_URL}}`, `{{PRIVACY_POLICY_URL}}`, `{{TERMS_URL}}`, `{{EFFECTIVE_DATE}}`, `{{COUNTRY}}`, `admobPublisherId`).
- Created `tool/build_legal.dart` generating both `assets/legal/` and `legal-site/` (pure static HTML/CSS, light/dark `prefers-color-scheme`, zero JS/external requests/emojis), plus `--check` mode.
- Verified: `dart run tool/build_legal.dart` generated all files; `dart run tool/build_legal.dart --check` exited `1` listing the unfilled placeholders to be filled before release.

---
### T8.2.b — Static GitHub Pages site & in-app legal pages (`SettingsScreen` + `url_launcher`)
⏳ STARTED
✅ DONE
- Added `assets/legal/` to `pubspec.yaml`.
- Created `LegalDocumentModal` (`lib/features/settings/legal_document_modal.dart`) loading offline `assets/legal/privacy_policy.md` / `terms.md` and hiding `"Open online version"` unless `legal_config.json` has a non-placeholder `https://` URL (opened via `url_launcher`).
- Wired `LegalDocumentModal` into `SettingsScreen` Privacy Policy & Terms of Service rows.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/settings/` (3/3 passed).

---
### T8.2.c — Legal pages tests
⏳ STARTED
✅ DONE
- Created `test/core/legal/legal_pages_test.dart` (6 tests): verifies `assets/legal/` and `legal-site/` generation, HTML validity (no JS/external fonts/trackers, dark-mode CSS), `app-ads.txt` format, `--check` placeholder detection, `LegalDocumentModal.isValidOnlineUrl`, zero emojis, and `LegalDocumentModal` rendering in light & dark themes at `360x640`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/core/legal/legal_pages_test.dart` (6/6 passed).

---
### T8.3.a — Daily Challenge naming & `GameMode.daily`
⏳ STARTED
✅ DONE
- Added `GameMode { level, daily }` (`game_config.dart`) and `GameUiState.mode` (`game_controller.dart`); made `GameScreen.levelId` optional and removed `levelId: 0` from `/daily/play` route (`routes.dart`).
- Updated `GameHeaderBar` to display `"Daily Challenge"` + formatted date (e.g. `"Fri, 4 Dec"`), `PauseModal` quit/restart confirmations to use Daily wording, `RuleIntroModal` to show `"TODAY'S TWIST"` when `isDaily` is true, and `LevelFailedScreen` to show `"Out of moves on Daily Challenge"`.
- Added tests in `test/features/daily/daily_screen_test.dart` verifying `GameMode.daily`, zero `Level \d+` text in daily UI, and that daily completion never alters `highestUnlockedLevel` or `levels`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/daily/` (all passed).

---
### T8.3.b — Curated RuleDemo layouts (`tool/build_rule_demos.dart` -> `assets/rule_demos/demos.json`)
⏳ STARTED
✅ DONE
- Extracted pure-Dart `RuleDemoSpec`, `RuleDemoVisual`, and `RuleDemoRegistry` to `lib/features/rule_intro/rule_demo_spec.dart` (re-exported by `rule_demo.dart`).
- Replaced random filler grid letters with empty/hidden cells (`''`), made all allowed & disallowed demo paths 100% disjoint, and enforced single-rule violations for combined demos.
- Created `tool/build_rule_demos.dart` and generated `assets/rule_demos/demos.json` (22 single rule+param demos + 42 multi-rule combo demos) using common words from `assets/dictionary/words.txt`.
- Added `assets/rule_demos/` to `pubspec.yaml` and loaded `demos.json` in `SplashScreen`.
- Added `test/features/rule_intro/rule_demo_test.dart` verifying every rule+param & combo in `levels.json` and daily pool has a curated demo with valid WordNet-defined words, contiguous paths, zero orphan tiles, and light/dark animation loops.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test test/features/rule_intro/` (10/10 passed).

---
### T8.4.a — CR3 audit
⏳ STARTED
✅ DONE
- Audited repository for leftover `"100% offline"`, `"no ads"`, `"no network"`, `"5/level"`, and `"schema v4"` claims; updated `README.md` and `docs/GAME_LOGIC_SPEC.md`.
- Verified offline/airplane mode simulation (`FakeNetworkStatusService(initialOnline: false)`), non-blocking post-splash SDK/UMP init, `adShowing` lifecycle/audio/TTS guards, 3-hint economy + refill persistence, invalid-traffic safeguards (no auto-clicks/banners/interstitials, 5s/15s/45s backoff max 3, no live IDs in source), and policy-sensitive `Ad +3` labelling.
- Verified: `flutter test` (`147/147` passed).

---
### T8.4.b — `docs/ADMOB_SETUP.md` & final docs/tests
⏳ STARTED
✅ DONE
- Created `docs/ADMOB_SETUP.md` covering Audit findings, AdMob console steps, ID/flag mapping table, Google Play Console Data Safety & Ads declarations, First Build Verification checklist, Go-live sequence, and Common errors & fixes.
- Updated `README.md` (with legal-review disclaimer), `docs/GAME_LOGIC_SPEC.md` (§15 CR3), and `docs/TASKS.md`.
- Verified: `dart format .`, `flutter analyze` (0 issues), `flutter test` (`147/147` passed). No build commands run per CR3.

🏁 PROJECT COMPLETE (CR3) — All Change Request #3 tasks and UX fixes finished and verified.
