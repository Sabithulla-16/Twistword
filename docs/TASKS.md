# TWISTWORD — TASK BACKLOG

Execute top to bottom. Split big tasks into sub-tasks (`T3.6.a`, …). Tick `- [x]` when done AND verified (AGENTS.md §6). Log every task in `docs/WORK_LOG.md`. **Never wait for approval between tasks.**

Legend: 🎨 = fetch the Stitch screen first · 🧠 = pure logic · 🔗 = wiring

---

## PHASE 0 — SETUP

- [x] **T0.1 Read the docs.** Read AGENTS.md, DESIGN_SPEC.md, GAME_LOGIC_SPEC.md, STITCH_WORKFLOW.md fully. Create the work log header. `git init`.
- [x] **T0.2 Stitch discovery.** Follow STITCH_WORKFLOW §1–2: list MCP tools, find project, index all screens, download screenshots + code to `docs/stitch/`, write `SCREEN_INDEX.md` and `DESIGN_TOKENS.md`.
- [x] **T0.3 Create the Flutter project** (`twistword`, Android only needed; package `com.twistword.app` unless the repo already exists). Portrait lock. Add dependencies: `flutter_riverpod`, `go_router`, `shared_preferences`, `audioplayers`, `equatable` (optional), `flutter_lints`. App name "TwistWord". Set min SDK sensibly.
- [x] **T0.4 Folder structure + assets registration.** Create the layout from AGENTS.md §7; register fonts/audio/dictionary/levels in `pubspec.yaml`; add `tool/` for asset-build scripts.

## PHASE 1 — FOUNDATION

- [x] **T1.1 Design system tokens.** `core/theme/*`: colors (light+dark `ThemeExtension`), text styles, spacing, radii, shadows, `ThemeData` for both modes; bundle Nunito. Acceptance: a debug "theme gallery" widget test renders all tokens in both modes.
- [x] **T1.2 Shared widgets** (each with widget tests, both themes): `LetterTile` (states: normal/selected/valid/invalid/restricted/special; animated), `PrimaryButton`, `SecondaryButton`, `GameCard`, `ModalContainer` (scrim + animated card), `StarRow` (0–3 stars, sizes), `GameProgressBar`, `AppBottomNav` (Home/Levels/Collection/Settings), `AppHeader`, `ToggleTile`, `StatChip` (stars/coins).
- [x] **T1.3 Storage layer 🧠.** `SettingsRepository`, `ProgressRepository`, `GameSaveRepository` (in-progress snapshot) over `shared_preferences`, versioned JSON, corruption-safe, with unit tests (round-trip, reset, migration fallback).
- [x] **T1.4 App shell 🔗.** `app.dart`, `routes.dart` (go_router: `/splash`, `/onboarding`, `/home`, `/levels`, `/collection`, `/settings`, `/game/:levelId`, `/complete`, `/failed`), `ShellRoute` for bottom-nav screens, global theme mode from settings, providers bootstrap. Placeholder pages are allowed ONLY temporarily in this task; they must all be replaced by Phase 3.
- [x] **T1.5 Audio + haptics services.** `AudioService` (sfx pool + looping music, respects settings, safe if assets missing) and `HapticsService` (respects the vibration setting). Provide Riverpod providers.

## PHASE 2 — GAME ENGINE (pure Dart, unit-tested)

- [x] **T2.1 Models 🧠.** `Tile`, `Position`, `Board`, `LevelDef`, `Goal`, `RuleSpec`, `GameSnapshot`, `SubmitResult`, `GameConfig`. Equatable/immutable, JSON (de)serialization for snapshots + levels.
- [x] **T2.2 Seeded RNG 🧠.** `SeededRandom` with serializable state; tests for determinism.
- [x] **T2.3 Dictionary asset + build tool 🧠.** `tool/build_dictionary.*`, `tool/blocklist.txt`, produce `assets/dictionary/words.txt` (3–8 letters). `Dictionary` + `Trie` loader (isolate). Optional `definitions.json` best-effort. Tests.
- [x] **T2.4 Rules engine 🧠.** `LevelRule` interface + all 7 MVP rules + `RuleRegistry` + combination logic + tests for each (GAME_LOGIC_SPEC §4).
- [x] **T2.5 Selection logic 🧠.** Adjacency (4/8-dir), path add/backtrack/validate, restricted tiles, rule `canExtend`. Tests.
- [x] **T2.6 Scoring 🧠.** Letter values, length multipliers, special-tile bonus, rule adjustments. Tests.
- [x] **T2.7 Letter generator + board generator 🧠.** Weighted seeded generator, vowel ratio, rare-letter caps, specials; initial board generation with solver validation (§9–10).
- [x] **T2.8 Solver 🧠.** Trie-pruned DFS honoring rules; `findAll`, `bestWord`; benchmark test.
- [x] **T2.9 Gravity + refill + dead-board guard 🧠.** Per-tile movement records for animation; guarantees no empty cells; auto-reshuffle fallback. Tests.
- [x] **T2.10 GameEngine 🧠.** `submit()` pipeline (§7), goals, stars, helpers (hint/shuffle/undo/restart), snapshots, `SubmitResult`. Tests incl. undo determinism.
- [x] **T2.11 Levels data 🧠.** `assets/levels/levels.json` with the 30 levels from GAME_LOGIC_SPEC §12 + loader + validation. Test: all levels parse and all rules resolve.
- [x] **T2.12 Balance simulation 🧠.** Test/tool that plays every level with a greedy bot over many seeds; report completion rate & moves-used; tune goals/moves until chapter 1 ≈ 90%+, chapter 2 ≈ 80%+, chapter 3 ≈ 70%+ greedy completion while remaining non-trivial. Log the final table.
- [x] **T2.13 GameController 🔗.** Riverpod `Notifier` wrapping the engine: status machine (§14), intents (`selectTile`, `dragEnter`, `clearSelection`, `submit`, `hint`, `shuffle`, `undo`, `restart`, `pause`, `resume`), emits animation events, autosaves snapshot, handles lifecycle pause. Tests with a fake clock/animation-complete callback.

## PHASE 3 — SCREENS (each built WITH its logic)

Every screen: fetch Stitch first, build real UI + real state, light/dark, multi-size verified, tests for its logic.

- [x] **T3.1 Splash 🎨🔗.** Logo, floating animated tiles, tagline, loader. Real init: load settings/progress, build dictionary+trie in isolate, load levels, preload audio, then route: first launch → onboarding, else home. Minimum visible time ≈ 1–1.5 s but never delay once ready beyond ~2 s; show a graceful error + Retry if init fails.
- [x] **T3.2 Onboarding 🎨🔗.** 3 pages (PageView) with the illustrations drawn in Flutter (STAR selection, NO LETTER E disabled tiles, gravity before/after with arrows), indicators, Skip, Next, "Let's Play"; persists `onboardingDone`; navigates Home. Animated illustrations are welcome but must be light.
- [x] **T3.3 Home 🎨🔗.** Header (logo, total stars, coins, settings icon → Settings), welcome section, **Continue card** (current level, progress, stars, miniature grid rendered from the actual level's seed board, PLAY NOW → resumes in-progress game or starts the highest unlocked level; shows Rule Intro first if due), Daily Challenge card (visible, "Coming Soon" state), quick access (Word Collection, Achievements → Coming Soon), bottom nav. Data from `ProgressRepository`.
- [x] **T3.4 Level Select 🎨🔗.** Header with total stars; chapter info with real completed count + progress bar; 3-column scrollable grid; states Completed (stars) / Current (coral highlight) / Locked (muted + lock, tap = gentle shake, no navigation); upcoming chapter indicators (locked info); tapping a playable level → Rule Intro (if due) → Game. Scrolls the current level into view on open.
- [x] **T3.5 Rule Intro modal 🎨🔗.** Reusable overlay on `ModalContainer`: level number, "A New Twist!", mini-grid illustration generated for the specific rule (restricted letters shown muted), rule card, valid vs invalid examples with Allowed/Not-Allowed indicators, `GOT IT, LET'S PLAY`, `Back to Levels`. Supports multi-rule (combo) levels (carousel or stacked cards). Marks the rule as seen.
- [x] **T3.6 Game Screen 🎨🔗** (largest task; split into sub-tasks):
  - [x] T3.6.a Layout (header with pause + level + live 3-star indicator, rule banner with ⓘ, score/goal/progress/moves, grid area, word preview, action row) with **no scroll** at all supported sizes; adaptive tile size.
  - [x] T3.6.b Grid widget: stable-keyed tiles from engine state, tap + drag selection with painter for the connecting path line, backtracking, restricted tile styling, special tile styling, haptic/sound per selection.
  - [x] T3.6.c Word preview + Submit: live word, potential score, ✕ clear, Submit enabled only when the word is currently valid; invalid feedback (red + shake + reason text: "Not a word", "Breaks the rule: …", "Already found", "Too short").
  - [x] T3.6.d Animations: clear (pop/fade), gravity fall (staggered), refill drop-in, score count-up, floating `+points`, progress bar animation, input lock during animation.
  - [x] T3.6.e Helpers: Hint (highlight path, badge count), Shuffle (animated), Undo (animated reverse), disabled states at 0.
  - [x] T3.6.f Goal types UI (score / words / combined) shown correctly in the goal bar; remaining-moves warning at ≤ 2 moves.
  - [x] T3.6.g Back button / app-background → Pause. Autosave + resume.
  - [x] T3.6.h Optional definition toast after a valid word when "Show Word Definitions" is on.
- [x] **T3.7 Pause modal 🎨🔗.** Summary (level, score, moves, stars), Resume, Restart (confirm if `confirmRestart` is on), Settings (opens Settings and returns to the paused game), Quit to Level Select (confirm; keeps autosave rules per spec: quitting abandons the in-progress game and clears it). Game timer/input fully frozen while open.
- [x] **T3.8 Level Complete 🎨🔗.** Celebration header with light confetti/sparkles, animated stars (earned gold / unearned grey), score card (level, score, target, words found, moves left, best word), rewards (stars, coins gained), NEXT LEVEL (disabled/hidden on level 30 → Level Select + "All levels complete" message), REPLAY, LEVEL SELECT. **Persist** progress (best stars/score, unlock next, total stars, coins, stats, word collection) exactly once.
- [x] **T3.9 Level Failed 🎨🔗.** Encouraging copy, final vs target score with incomplete progress, performance summary, strategy card (rotate a few tip messages, tailored to the rule when possible), TRY AGAIN (restarts same seed), LEVEL SELECT, optional GET A HINT (restarts level and pre-highlights the best first word, or shows the best first word's length/letters as a tip). Doesn't alter earned stars.
- [x] **T3.10 Settings 🎨🔗.** Sound FX, Music, Vibration toggles (instant effect), Theme Light/Dark/System (applies globally instantly), Show Word Definitions, Confirm Before Restarting, Reset Progress (confirm dialog → wipes progress and returns to a clean state), About (logo, version from `package_info_plus` or constant `1.0.0`, description), Privacy Policy / Terms / Credits (simple in-app text pages or bottom sheets; include credits for the word list/fonts/sounds). All persisted.
- [x] **T3.11 Collection tab.** Bottom-nav "Collection": designed "Coming Soon" state that shows the real count of words found so far. (Achievements likewise.)

## PHASE 4 — INTEGRATION

- [x] **T4.1 End-to-end flow wiring.** Splash → (Onboarding) → Home → Level Select → (Rule Intro) → Game → Pause/Complete/Failed → back; Settings reachable from Home, nav, and Pause; correct back-stack behavior (no returning into finished games, no duplicate routes).
- [x] **T4.2 Progress rules.** Sequential unlocking, chapter unlocking, replay doesn't lock anything, best-of semantics, coins improvement payout, resume vs new game logic, rule-intro-seen persistence. Integration tests.
- [x] **T4.3 Settings effects everywhere.** Theme live switch, SFX/music/vibration respected by all screens and the game, definitions toggle in game, confirm-restart toggle in Pause.
- [x] **T4.4 Lifecycle & edge cases.** App killed mid-game → resume exact state; low-memory restore; rapid-tap spam; double-submit guard; rotation locked; back-button behaviour on every screen; reset progress while a save exists.
- [x] **T4.5 Integration test** (`integration_test/` or widget-level full-flow): fresh install → onboarding → level 1 played to completion with a scripted engine-solved path → level 2 unlocked and visible; fail path on a level with 0 moves left; reset progress.

## PHASE 5 — POLISH & QA

- [x] **T5.1 Animation & feel pass.** Consistent durations/curves (put in `AppMotion`), tile press feedback, page transitions, modal transitions, button press states, success/fail juice. Maintain 60 fps (profile-mode check if a device is available).
- [x] **T5.2 Audio pass.** Synthesize/choose sounds, balance volumes, music loop, mute behaviors, ducking on pause; app icon + native splash.
- [x] **T5.3 Responsive audit.** 360×640, 390×844, 412×915, tablet-ish 600×960; text scale 1.3; Game Screen never scrolls and the grid stays square and ≥ 44dp tiles.
- [x] **T5.4 Theme audit.** Every screen/modal/dialog in both themes: contrast (≥ 4.5:1 for body text), no hardcoded colors (`grep` for `Color(0x`/`Colors.` outside `core/theme`).
- [x] **T5.5 Offline audit.** Confirm no network usage (no `INTERNET` permission in the release manifest unless required by tooling); everything works in airplane mode.
- [x] **T5.6 Performance audit.** Cold start time, dictionary load time (isolate), solver timing, memory; fix hotspots.
- [x] **T5.7 Code health.** Remove dead code/prints/TODOs, finalize `flutter analyze` clean, formatting, doc comments, test coverage report for `engine/` (target ≥ 85%).
- [x] **T5.8 Docs.** `README.md` (run/test/build, architecture, how to add a rule, how to add a level, asset build tools, credits).
- [x] **T5.9 Final MVP verification.** Walk through all 13 MVP Completion Criteria (DESIGN_SPEC §7) and log evidence for each. `flutter build apk --release`; copy the APK path into the log.
- [x] **T5.10 🏁 Final entry** in the work log and the brief final message to the owner.


## PHASE 6 — CHANGE REQUEST #1

- [x] **T6.1** Star rules (moves-used thresholds via balance simulation) + live 3-star header, Pause & Level Complete updates
- [x] **T6.2** Live word validity indicator (O(length) trie+rule+adjacency check, preview states, path/tile colors, soft tick + light haptic)
- [x] **T6.3** Hint system rework (letter-by-letter tile highlight + order badges, prefix continuation, dead-end backtrack, 5 charges/level)
- [x] **T6.4** Background music fix (60-90s seamless loop, dedicated AudioPlayer, AudioContext, lifecycle pause/resume, Pause/TTS ducking, debug log)
- [x] **T6.5** Full offline dictionary meanings (WordNet-backed build script for all 80,240 words, fast indexed store, DefinitionRepository, coverage doc, Credits)
- [x] **T6.6** Meaning card during gameplay (reserved slot, no layout shift/scroll, POS + meaning + TTS speaker + dismiss + auto-hide)
- [x] **T6.7** Voice reading (TTS via flutter_tts, AndroidManifest TTS_SERVICE query, settings toggles/rate, BGM ducking, MeaningCard & Collection integration)
- [x] **T6.8** Bulletproof persistence, schema v1→v2 migration & full Word Collection screen (search, sort, length filter, bottom sheet, reset)
- [x] **T6.9** Update docs (GAME_LOGIC_SPEC.md, README.md, WORK_LOG.md), full verification gate & release APK build


## PHASE 7 — CHANGE REQUEST #2

- [x] **T7.1.a 🧠 Strict dictionary:** WordNet-only real definitions (no neutral fallback), remove proper nouns/abbreviations/junk/variants, commonness rank, `tool/words_before_cleanup.txt`, `docs/removed_words.txt`, `docs/dictionary_coverage.md`, debug trie-definition assertion, save migration, tests.
- [x] **T7.1.b 🧠 Selection change:** Tapping first tile clears entire selection (soft haptic + path fade-out), tapping last tile backtracks, tapping middle tile blocked, dragging back to first does not clear, update `GAME_LOGIC_SPEC.md` §3, tests.
- [x] **T7.1.c 🧠🔗 New board model:** Planted words, no gravity/no refill, struck tiles stay; deterministic isolate generator, auto move limits, dead-end solver + "No way forward" modal, updated undo/shuffle/hint/live validity, struck tile UI, onboarding p3, home mini-grid, pause/complete move thresholds, schema v3 save migration, tests.
- [x] **T7.2.a 🧠🎨 Level expansion (5 chapters × 15 = 75 levels):** Implement all 15 `LevelRule` plugins + `RuleSet.isSatisfiable()`, 75 levels in `assets/levels/levels.json`, re-fetch Stitch Level Select & build 5-chapter sliver UI with boss levels, progress migration, 75-level balance simulation, tests.
- [x] **T7.2.b 🎨🔗 Rule Intro animated demonstrations:** `RuleDemo` widget per rule (allowed + not-allowed loop, reduced-motion static frames), multi-rule stepper (`seenRuleIntros` + combined summary), Game Screen multi-rule banner, tests.
- [x] **T7.3.a 🔗 Remove "Coming Soon":** Remove all "Coming Soon" labels/states across app, remove Achievements placeholder from Home & update layout, update `DESIGN_SPEC.md`, `README.md`, tests.
- [x] **T7.3.b 🎨🔗 Daily Challenge (no backend):** Stitch design for `/daily` + variants, deterministic FNV-1a daily puzzle generator + weekday difficulty, local daily tracking/streak/rewards/clock/midnight rollover, Daily screen + Home card states + Daily Complete/Failed/Pause, tests (14 fixed dates + 365 consecutive days + fake clock).
- [x] **T7.4.a 🎨 Replace every emoji with proper icons:** `AppIcons` class, replace all emojis/pictographs across `lib/`, `assets/`, `docs/`, `test/` with Material/custom icons, add emoji-scan test, update `AGENTS.md`.
- [x] **T7.4.b Final regression, docs & release build:** End-to-end walkthrough, re-run all tests/75-level balance/365-day daily/emoji scan/`flutter analyze`/offline/perf/responsive/light-dark audits, confirm no dead gravity/refill/coming-soon code, update `README.md`, `GAME_LOGIC_SPEC.md`, `DESIGN_SPEC.md`, `TASKS.md`, `WORK_LOG.md`, `flutter build apk --release`, `PROJECT COMPLETE (CR2)`.


## PHASE 8 — CHANGE REQUEST #3

- [x] **T8.0 AGENTS.md amendments & UX fixes:** Update AGENTS.md offline/ads rule; remove Star Thresholds row from `LevelCompleteScreen`; make Home Daily Challenge countdown update continuously every second.
- [x] **T8.1.a Official AdMob & UMP docs:** Fetch current `google_mobile_ads` & UMP Flutter guides, verify Flutter/Dart/Android SDK compatibility.
- [x] **T8.1.b Hint economy:** `freeHintsPerLevel = 3`, `hintsPerRewardedAd = 3`, `maxAdRefillsPerLevel = 3`, persist `hintsLeft` & `adRefillsUsed` (schema v5), `stats.adsWatched`.
- [x] **T8.1.c Ad service architecture:** `core/ads/` (`ad_config.dart`, `rewarded_ad_service.dart` + Google/fake impls, `consent_service.dart`, `network_status_service.dart` via `connectivity_plus`, `hint_ad_controller.dart`), non-blocking post-splash init.
- [x] **T8.1.d Hint button UI & state machine:** Ad icon, loading spinner, wifi-off overlay, "+3 hints" animation, first-time tooltip, `adShowing` audio/TTS/lifecycle guard.
- [x] **T8.1.e Android native config:** `AndroidManifest.xml` (`INTERNET`, `ACCESS_NETWORK_STATE`, `AD_ID`, `APPLICATION_ID` placeholder), `build.gradle.kts` (`minSdk`/`compileSdk`/`manifestPlaceholders`), ProGuard/R8 check (no build).
- [x] **T8.1.f Consent (UMP) & Settings:** Non-blocking UMP consent check + Settings `"Ad privacy choices"` row when required.
- [x] **T8.1.g Rewarded-ad & hint tests:** State machine (all rows), `ad_config` debug/release/source-grep, hint button light/dark/360x640, lifecycle `adShowing`, daily + normal modes.
- [x] **T8.2.a Legal single source of truth:** `legal/legal_config.json`, `legal/privacy_policy.md`, `legal/terms_of_service.md`, `tool/build_legal.dart` with `--check`.
- [ ] **T8.2.b Static GitHub Pages site & in-app legal:** `legal-site/` (`index.html`, `twistword/privacy-policy/index.html`, `twistword/terms/index.html`, `app-ads.txt`, `.nojekyll`, `404.html`, `README.md`), `assets/legal/`, Settings > About `url_launcher`.
- [ ] **T8.2.c Legal tests:** Generator outputs, HTML checks, `--check` placeholder detection, in-app legal pages light/dark, no emoji.
- [ ] **T8.3.a Daily Challenge naming & `GameMode.daily`:** Remove all `Level 00/0` labels from daily mode, use `"Today's Twist"` / `"Daily Challenge Complete"`, `GameMode.daily` with `dailyKey`, tests.
- [ ] **T8.3.b Curated RuleDemo layouts:** `tool/build_rule_demos.dart` -> `assets/rule_demos/demos.json` (strict common words only, no orphan/random letters), update `RuleDemo` & tests.
- [ ] **T8.4.a CR3 audit:** Audit offline/network assertions, airplane mode simulation, ad+audio/TTS/lifecycle/save/daily interactions, 3-hint tests, dependencies, invalid-traffic & policy-sensitive UI.
- [ ] **T8.4.b `docs/ADMOB_SETUP.md` & final docs/tests:** Write `docs/ADMOB_SETUP.md`, update `README.md`, `GAME_LOGIC_SPEC.md`, `TASKS.md`, `WORK_LOG.md`, run `dart format .`, `flutter analyze`, `flutter test`, log `PROJECT COMPLETE (CR3)`.
