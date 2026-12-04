# TwistWord — GAME LOGIC SPEC

Exact algorithms and data for the pure-Dart engine (`lib/features/gameplay/engine/` + `models/`). No Flutter imports in this layer. All numbers below live in one `GameConfig` class so they can be tuned.

---

## 1. Core models

```dart
enum TileState { normal, selected, restricted, special }   // valid/invalid are transient UI feedback, not stored state

class Tile {
  final int id;          // unique per tile instance (stable across gravity, used for animation keys)
  final String letter;   // single uppercase A-Z
  final bool special;    // peach highlight tile (bonus), see §8
}

class Position { final int row, col; }   // row 0 = top, col 0 = left

class Board {                              // 6x6 default
  final int rows, cols;
  final List<List<Tile?>> cells;           // null = empty (only transiently during clear/gravity)
}

class GameSnapshot {                       // everything needed for undo
  Board board; int score; int movesLeft; List<String> foundWords;
  int rngState; int nextTileId; int hintsLeft, shufflesLeft, undosLeft;
}
```

Level definition (data, not code):

```dart
class LevelDef {
  final int id;                 // 1..30 (global)
  final int chapter;            // 1..3
  final String? introRuleId;    // set if this level introduces a NEW rule → show Rule Intro popup
  final List<RuleSpec> rules;   // 0..n rules active (RuleSpec = id + params)
  final Goal goal;              // see §6
  final int maxMoves;
  final int seed;               // deterministic board generation
  final int gridSize;           // 6 for MVP
}
```

Levels live in `assets/levels/levels.json` (or a Dart const list) and are validated at startup in debug.

---

## 2. Dictionary

- Source: open word list (ENABLE or similar). Build script `tool/build_dictionary.dart` (or `.py`) produces `assets/dictionary/words.txt`.
- Filter: lowercase `a–z` only, length **3–8**, one word per line, sorted.
- Remove offensive words with `tool/blocklist.txt` (slurs, explicit terms). Keep the blocklist file in the repo.
- Load in an isolate at splash → build a **Trie** (`Map<int, TrieNode>` or array children) → expose `Dictionary.contains(word)` and `Trie` for the solver.
- Optional definitions: `assets/dictionary/definitions.json` (word → short meaning). Best-effort: if a definition is missing, show nothing. Controlled by the "Show Word Definitions" setting.
- Max selectable word length = 8 (= dictionary max).

---

## 3. Selection & adjacency

- **Adjacency:** default 8-direction. If the `NoDiagonal` rule is active → 4-direction only.
- A path is a list of positions, each adjacent to the previous, **no tile used twice**.
- **Tap** an unselected adjacent tile → append. **Tap the first tile of the current path** (at any length ≥ 1) → clear the entire selection (soft haptic + quick path fade-out). **Tap the last selected tile** (when length ≥ 2) → remove only that last tile (backtrack). **Tap a middle tile** → ignore with soft blocked feedback. **Tap a non-adjacent tile** → ignore (light haptic).
- **Drag**: pointer moves over tiles; entering an adjacent unselected tile appends; entering the previous tile (second to last) backtracks. Dragging back onto the first tile does NOT clear (at length 2 it backtracks to 1; at length ≥ 3 it is ignored). Use a hit radius ~60% of the tile to avoid diagonal mis-triggers. Releasing does NOT submit.
- **Restricted tiles** (e.g. letter E under NoLetter-E) cannot be selected: ignore the tap, play a soft "blocked" feedback.
- Rules may further restrict *next-tile validity* via `canExtend` (e.g. DownwardOnly).
- Word preview shows the letters + the **potential score** (§5) live, even if the word isn't valid yet (show potential only when the word is valid; otherwise show "—").
- A "clear selection" control (✕ on the preview) empties the path.

---

## 4. Rule engine

```dart
abstract class LevelRule {
  String get id;
  String get title;            // "NO LETTER E"
  String get description;      // one-sentence explanation
  String get validExample;     // "STAR"
  String get invalidExample;   // "TREE"
  bool isTileRestricted(Tile t, Board b)            => false;   // muted & unselectable
  bool canExtend(List<Position> path, Position next, Board b) => true; // path-level constraint
  bool isWordAllowed(String word)                   => true;    // word-level constraint (checked on submit, and live)
  int  adjustScore(String word, int score)          => score;   // optional modifier
  bool get disablesDiagonals                        => false;
}
```

A level's effective validity = **ALL** active rules pass (logical AND). `RuleRegistry` maps `id → factory(params)`. Adding a rule = one new file + one registry line + (optionally) a level using it.

### MVP rule catalog

| Rule id | Params | Behaviour | Title shown |
|---|---|---|---|
| `no_letter` | `letter` | Tiles with that letter are restricted; words containing it are invalid. | NO LETTER E |
| `min_length` | `n` | Words shorter than n are invalid. | MIN LENGTH 4 |
| `exact_length` | `n` | Only words of exactly n letters are valid. | EXACTLY 5 LETTERS |
| `downward_only` | – | Each next tile must be in a **strictly lower row** than the previous (row+1) and adjacent (diagonal-down allowed unless NoDiagonal also active). Max word length therefore ≤ grid rows. | DOWNWARD ONLY |
| `no_diagonal` | – | 4-direction adjacency only. | NO DIAGONALS |
| `min_vowels` | `n` | Word needs ≥ n vowels (A E I O U). | AT LEAST 2 VOWELS |
| `must_contain` | `letter` | Word must contain that letter. | MUST USE "R" |

Combos (chapter 3) simply list 2 rules. Make sure the Rule Banner can show multiple rules (stack/chips) and the Rule Intro popup can show multiple.

**Rule Intro popup** shows when `LevelDef.introRuleId != null` **and** the player hasn't seen that rule intro yet (persist `seenRuleIntros` set). It does NOT show on replays unless the level is the first time for that rule. Provide an info (ⓘ) button on the Game Screen rule banner to re-open the rule explanation any time.

---

## 5. Scoring

```
base      = sum(letterValue[c]) * GameConfig.letterScale          // letterScale = 5
lengthMul = {3: 1.0, 4: 1.5, 5: 2.0, 6: 3.0, 7: 4.0, 8: 5.0}
score     = round(base * lengthMul[len])
score     = rule.adjustScore(...)  for each active rule (default no change)
```

Letter values (Scrabble-like): A1 B3 C3 D2 E1 F4 G2 H4 I1 J8 K5 L1 M3 N1 O1 P3 Q10 R1 S1 T1 U1 V4 W4 X8 Y4 Z10.

Example: `STAR` = (1+1+1+1)=4 ×5 = 20 × 1.5 = **30**.

**Special (peach) tile:** a word containing a special tile gets **+50% score** (applied after length multiplier). Specials are placed at generation (0–2 per board) and on refill with probability `specialChance = 0.04` (only from chapter 2 onward; chapter 1 has none).

---

## 6. Goals, moves, stars

```dart
sealed class Goal { }
class ScoreGoal(int target)
class WordsGoal(int count, {int minLength = 3})
class CombinedGoal(int targetScore, int wordCount)
```

- **A move = one valid word submission.** Invalid words, rule violations and already-found words **do not** consume a move.
- A word can only be found **once per level** (duplicate → "Already found" feedback, no move used).
- Level **completes immediately** when the goal is met (after the animations of that submission finish).
- Level **fails** when `movesLeft == 0` and the goal isn't met.
- **Stars (on completion):** 3★ if `movesLeft >= ceil(maxMoves * 0.5)`; 2★ if `movesLeft >= ceil(maxMoves * 0.25)`; else 1★. Show the 3-star progress indicator in the header live, based on the moves left (stars drop as moves are used), so players see what they're playing for.
- Best stars per level only ever increase. Best score keeps the max.
- **Coins:** on completion award `10 × starsEarned` the first time a star tier is reached for that level (pay only the improvement over previous best). Coins are cosmetic in the MVP (displayed on Home and Level Complete). The **Home "star currency"** = total stars earned.

---

## 7. Submit pipeline (single, deterministic function)

`GameEngine.submit()`:

1. Path length ≥ 3? else → `invalid(tooShort)`.
2. Build word string. All active rules `isWordAllowed`? else → `invalid(ruleViolation, ruleId)`.
3. `dictionary.contains(word)`? else → `invalid(notAWord)`.
4. Already in `foundWords`? else → `invalid(duplicate)`.
5. Push **snapshot** to undo stack (before mutating).
6. Compute score; `score += s`; `movesLeft -= 1`; add word to `foundWords`; track best word.
7. Remove used tiles (set cells to null).
8. **Gravity:** for each column, tiles fall down to fill gaps (stable order preserved). Record per-tile movement list `(tileId, from, to)` for animations.
9. **Refill:** for each column, fill the empty top cells with new tiles from `LetterGenerator` (seeded, §9). Record spawn list for animations.
10. **Dead-board guard:** run the solver on the new board under current rules; if fewer than `minPlayableWords` (=3) valid words are available, redo the refill with the next RNG draws (max 10 tries); if still dead → `autoShuffle` the board letters (free, flagged in result so UI can show a toast "No moves, board reshuffled").
11. Evaluate goal: if met → `completed`; else if `movesLeft == 0` → `failed`; else → `playing`.
12. Return a `SubmitResult` containing: status, wordScore, cleared positions, gravity moves, spawns, goal/fail state, flags (reshuffled, usedSpecial). The UI animates from this result; the engine state is already final.

---

## 8. Helpers

- **Hint:** run solver, pick the **highest-scoring** valid word not in `foundWords`; auto-select its path with a pulsing highlight (does NOT submit and does not use a move). Limit **3 per level**. If no word exists (shouldn't happen) → toast.
- **Shuffle:** permute the existing letters/tiles randomly (seeded RNG), ensure result has ≥ `minPlayableWords` words (retry up to 20 times). Limit **2 per level**. Doesn't consume a move. Clears the current selection.
- **Undo:** pop the last snapshot (restores board, score, moves, found words, RNG state, tile id counter). Limit **3 per level**; doesn't restore helper counters (undo itself consumes one undo). Disabled when the stack is empty.
- Buttons show remaining counts as small badges. A disabled button state when 0 left.
- **Restart:** resets to the level's initial state (same seed → identical starting board).

---

## 9. Deterministic randomness

- Implement a tiny serializable PRNG (e.g. **mulberry32** or xorshift32) in `core/utils/seeded_random.dart`. `state` is a single int, so snapshots can store/restore it. **Don't use `dart:math Random` in the engine.**
- `LetterGenerator`: weighted by English letter frequency (E 12.7, T 9.1, A 8.2, O 7.5, I 7.0, N 6.7, S 6.3, H 6.1, R 6.0, D 4.3, L 4.0, U 2.8, C 2.8, M 2.4, W 2.4, F 2.2, G 2.0, Y 2.0, P 1.9, B 1.5, V 1.0, K 0.8, J 0.15, X 0.15, Q 0.1, Z 0.07). **Q is always generated as part of nothing special: treat "Q" as a normal tile, but cap Q/J/X/Z to at most 2 on the board.** Reduce the weight of any letter restricted by `no_letter` to ~0 for *generated* tiles (so the board isn't full of dead tiles), but allow ≤ 2 restricted tiles for flavour at level start so the "restricted" visual appears.
- Guarantee vowel ratio on the board between 30% and 45% (re-draw otherwise).

---

## 10. Initial board generation (per level)

```
generateBoard(levelDef):
  rng = SeededRandom(levelDef.seed)
  for attempt in 0..50:
     board = fill grid via LetterGenerator(rng)
     apply vowel ratio + rare-letter caps
     words = solver.findAll(board, rules)
     if words.length >= minWords(level) && maxWordScore(words) >= someFraction of goal:
         return board
  fallback: best attempt seen
```

`minWords(level)` ≥ 12 for chapter 1, ≥ 8 for later chapters/rules with heavy restrictions. **Solvability check (at build/test time):** a test iterates all 30 levels and asserts that a greedy solver (always play the best available word) can complete the goal within `maxMoves` in most seeds — and that the goal is **not** trivially reachable in half the moves. Use this test to tune `target`/`maxMoves` in `levels.json`, and log final tuning results.

---

## 11. Solver

- Input: board, rules, trie. Output: all valid words with their paths (or best/first N).
- DFS from each cell, extend through allowed neighbours (adjacency + `canExtend` + restricted tiles), prune using trie prefix existence, stop at length 8 (or rule max).
- Dedupe by word string (keep highest-scoring path).
- Must run < ~150 ms for a 6×6 board on mid-range Android in an isolate; benchmark in a test with a generous bound on desktop.

---

## 12. Level plan (30 levels, 3 chapters) — starting values, tune with the solver test

Chapter 1 — **Word Beginnings** (levels 1–10). Chapter 2 — **Twist Tinkerer** (11–20). Chapter 3 — **Rule Benders** (21–30). Chapters unlock when the previous chapter's last level is completed (levels unlock sequentially).

| # | Rules | Goal | Moves | Intro rule? |
|---|---|---|---|---|
| 1 | – | Score 100 | 8 | – |
| 2 | – | Score 150 | 8 | – |
| 3 | min_length 4 | Score 150 | 8 | ✅ min_length |
| 4 | min_length 4 | Score 200 | 8 | |
| 5 | no_letter E | Score 150 | 8 | ✅ no_letter |
| 6 | no_letter E | Score 200 | 8 | |
| 7 | no_diagonal | Score 200 | 8 | ✅ no_diagonal |
| 8 | no_diagonal | Words 6 | 8 | |
| 9 | no_letter A | Score 220 | 8 | ✅ (new letter) |
| 10 | no_letter E + min_length 4 (boss) | Score 250 | 9 | ✅ combo |
| 11 | downward_only | Score 120 | 9 | ✅ downward_only |
| 12 | downward_only | Words 6 | 9 | |
| 13 | min_vowels 2 | Score 220 | 8 | ✅ min_vowels |
| 14 | min_vowels 2 | Words 7 | 8 | |
| 15 | exact_length 5 | Score 200 | 9 | ✅ exact_length |
| 16 | exact_length 5 | Words 5 | 9 | |
| 17 | must_contain R | Score 220 | 9 | ✅ must_contain |
| 18 | must_contain S | Score 240 | 9 | |
| 19 | no_letter T | Score 260 | 9 | ✅ (new letter) |
| 20 | downward_only + no_diagonal (boss) | Score 150 | 10 | ✅ combo |
| 21 | no_letter E + no_diagonal | Score 260 | 9 | ✅ combo |
| 22 | min_length 5 + no_letter S | Score 280 | 9 | ✅ combo |
| 23 | must_contain A + min_vowels 2 | Combined 250 + 6 words | 9 | ✅ combo |
| 24 | exact_length 4 + no_diagonal | Words 8 | 10 | ✅ combo |
| 25 | downward_only + min_vowels 2 | Score 140 | 10 | ✅ combo |
| 26 | no_letter E + must_contain R | Score 280 | 9 | ✅ combo |
| 27 | exact_length 5 + must_contain T | Words 6 | 10 | ✅ combo |
| 28 | no_diagonal + min_length 4 + no_letter A | Score 300 | 10 | ✅ triple |
| 29 | downward_only + no_letter E | Score 160 | 10 | ✅ combo |
| 30 | no_letter E + no_diagonal + min_vowels 2 (final boss) | Combined 320 + 7 words | 11 | ✅ triple |

Level seeds: `seed = 1000 + levelId * 7919`.

---

## 13. Persistence schema (versioned JSON in `shared_preferences`, v2)

```json
{
  "version": 2,
  "onboardingDone": false,
  "settings": {
    "sfx": true, "music": true, "vibration": true,
    "themeMode": "system", "showDefinitions": true, "confirmRestart": true,
    "readWordsAloud": false, "readMeaning": true, "speechRate": "normal"
  },
  "progress": {
    "highestUnlockedLevel": 1,
    "levels": { "1": { "stars": 3, "bestScore": 180, "completedAt": "ISO" } },
    "totalStars": 0, "coins": 0,
    "seenRuleIntros": ["no_letter"],
    "wordCollection": ["star", "stone"],
    "wordEntries": {
      "STAR": { "word": "STAR", "firstFoundAt": "ISO", "timesFound": 1, "bestScore": 25, "levelId": 1 }
    },
    "stats": { "wordsFound": 0, "bestWord": "", "bestWordScore": 0, "levelsCompleted": 0 }
  }
}
```

- **v1 → v2 migration:** v1 payloads auto-migrate to v2 preserving settings, levels, stars, coins, and converting `wordCollection` strings into `wordEntries`. Corrupt or unknown versions fall back to defaults without crashing.
- **In-progress game save:** persist the current level's snapshot (including `undoStack` capped at 3) immediately on submit, undo, shuffle, hint, pause, and app backgrounding. Cold-start resume opens `GameScreen` in `paused` state (`PauseModal`). Cleared on complete/fail/restart.
- **Reset Game Progress** wipes progress/stats/`wordEntries`/in-progress save while keeping settings; requires confirmation.
- **Word Collection:** full searchable, sortable, and length-filterable encyclopedia backed by `wordEntries` and `DefinitionRepository` (`assets/dictionary/meanings.twd`), with TTS playback and detail bottom sheet.
- **Star Rules:** each level defines `star3MaxMoves` and `star2MaxMoves` (`1 <= star3MaxMoves < star2MaxMoves < maxMoves`); `movesUsed <= star3MaxMoves` → 3 stars, `<= star2MaxMoves` → 2 stars, else 1 star.
- **Hint & Live Validity:** hints (`5` per level) reveal one tile at a time (`1`, `2`, `3`…) without auto-selecting or consuming moves; dead-end selections show a backtrack cue at 0 charge. `WordValidityEvaluator` evaluates live selection state synchronously in O(length) via the Trie + rules + board adjacency.

---

## 14. Game-flow state machine (controller)

```
idle → loading → playing ⇄ animating → (completed | failed)
playing → paused → playing
any → disposed
```

- `animating` locks input. The controller exposes `status`, `board`, `selectedPath`, `score`, `movesLeft`, `foundWords`, `lastResult` (for transient feedback), `helpers` counters, `stars preview`.
- Pause = stop accepting input, show Pause modal. App lifecycle `paused` → auto-open Pause + save snapshot.
- Back button on Game Screen = opens Pause modal (never exits directly).

---

## 15. Required unit tests (minimum)

- Adjacency 4/8-dir; path validation; backtracking.
- Each rule: restriction, word validity, `canExtend` edge cases (esp. downward_only and combos).
- Scoring table + special tile bonus + rounding.
- Gravity & refill: no nulls left, tile ids stable, column order preserved.
- Submit pipeline: invalid word doesn't consume a move; duplicate rejected; completion/fail transitions; star thresholds.
- Undo restores exact state incl. RNG (replay after undo gives identical refill).
- Determinism: same seed → identical initial board and identical sequence.
- Solver finds known words on a crafted board; respects rules; time bound.
- Persistence: round-trip, corrupt data fallback, reset.
- All 30 levels: boards generate, have ≥ `minWords`, goals reachable by greedy solver within `maxMoves` for ≥ 80% of simulated plays.

---

## 14. Change Request #2 Updates (CR2)

### Strict Dictionary (`tool/build_dictionary.py`)
- `assets/dictionary/words.txt` contains **53,929** 3–8 letter words, each backed by a genuine non-proper-noun, non-abbreviation, non-variant WordNet definition in `assets/dictionary/meanings.twd` (`0` neutral fallbacks).
- Each line stores `<word>\t<common_flag>` (`33,901` common words) so `BoardGenerator` prefers familiar words while accepting all 53,929 valid words.

### Planted-Word Board Model (No Gravity, No Refill)
- `BoardGenerator` deterministically plants `K` disjoint, rule-compliant words on contiguous self-avoiding paths (`List<PlantedWord>`) and fills remaining cells with seeded English-frequency letters (30–45% vowels, ≤ 2 rare letters, ≤ 2 flavor restricted tiles).
- Submitting a valid word marks its tiles `Tile.struck = true` in-place (dimmed + animated strike-through line). Tiles never move or refill; struck tiles cannot be selected again.
- Move limits & star thresholds are derived from `K`: `star3MaxMoves = K`, `star2MaxMoves = K + 1`, `maxMoves = K + slack` (slack: 4 in Ch1, 3 in Ch2–3, 2 in Ch4–5).
- After each submit, `BoardSolver.checkGoalReachable` (40 ms budget) checks if the goal is still reachable; if provably unreachable, `GameStatus.noWayForward` opens `NoWayForwardModal` (Undo / Restart / Level Select; or Level Failed if no undos remain).
- **Shuffle** rearranges only unstruck tiles (re-planting remaining words if possible, else solver-verified permutation). **Hint** prefers intact planted words letter-by-letter, falling back to `BoardSolver.bestWordKeepingGoalReachable`.

### 15-Rule Catalog & 75-Level Campaign
- Added 8 rules (`max_length`, `max_vowels`, `starts_with`, `ends_with`, `no_repeat_letters`, `double_letter`, `rightward_only`, `start_on_edge`) alongside the 7 MVP rules, plus `RuleSet.isSatisfiable()` and animated `RuleDemo` steppers.
- Expanded campaign to **5 chapters × 15 levels = 75 levels** (`seed = 1000 + levelId * 7919`, boss levels at 15, 30, 45, 60, 75), with every rule/parameter introduced solo first.

### Offline Daily Challenge & Schema v4
- `DailyPuzzleGenerator` uses 32-bit FNV-1a (`"twistword-daily-v1|<dateKey>|<dictionaryVersion>"`) and `SeededRandom` with weekday difficulty (Mon–Tue 1 rule, Wed–Thu 1–2, Fri–Sat 2, Sun 2–3).
- `DailyRepository` & `DailyNotifier` track `history`, `currentStreak`, `bestStreak`, `maxDateSeen` (clock-rollback guard), midnight rollover, and first-completion-of-day coin rewards (`20 + 5 * min(streak, 7)`).
- Storage schema bumped to **v5** (`AppSaveData.currentVersion = 5`), auto-migrating v1–v4 saves.

---

## 15. Change Request #3 Additions

### Rewarded-Ad Hint Economy & State Machine
- `GameConfig.freeHintsPerLevel = 3`, `hintsPerRewardedAd = 3`, `maxAdRefillsPerLevel = 3` (applies to both `GameMode.level` and `GameMode.daily`; resets per attempt).
- `GameSnapshot` persists `hintsLeft` and `adRefillsUsed`; `PlayerStats` tracks `adsWatched`; `PlayerProgress` tracks `adHintTooltipSeen`.
- `HintAdController` (`lib/core/ads/hint_ad_controller.dart`) manages the 7-state hint button (`hasHints`, `adReady`, `adLoading`, `offline`, `loadFailedRetry`, `refillCapReached`, `adsDisabled`), connectivity-regained preloading, 5s/15s/45s backoff (max 3 auto retries), 8s tap-load timeout, and `adShowing` audio/TTS/lifecycle guards.

### Daily Challenge Mode & Curated Rule Demos
- Daily Challenge runs under `GameMode.daily` with `dailyKey` (`yyyy-MM-dd`) and never displays `Level 00` / `Level 0` labels or alters campaign `highestUnlockedLevel` / stars.
- `tool/build_rule_demos.dart` generates `assets/rule_demos/demos.json` for every rule+param and multi-rule combo using strict common words with disjoint paths and zero orphan/filler tiles.
