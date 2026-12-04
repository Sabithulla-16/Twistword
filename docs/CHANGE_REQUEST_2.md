# CHANGE REQUEST #2 — FOUR TASKS, EXECUTED CONTINUOUSLY

## Runner rules (apply to ALL four tasks)

- Follow AGENTS.md. Do not ask questions. Do not write per-task chat summaries. Report only in `docs/WORK_LOG.md`.
- Add every item below to `docs/TASKS.md` under the heading **"PHASE 7 — CHANGE REQUEST #2"** as tasks and sub-tasks (`T7.1`, `T7.1.a`, ...). Tick them when done. One git commit per sub-task.
- Run the full verification gate after each sub-task (format, `flutter analyze` with 0 issues, `flutter test`, light + dark, 360x640 / 390x844 / 412x915, no overflow, Game Screen never scrolls).
- Before changing any area, read the existing code for it. Update `docs/GAME_LOGIC_SPEC.md`, the tests and `README.md` so they match the new behaviour.
- For every UI change, re-fetch the relevant Stitch screen first. If a screen does not exist in Stitch, see the Stitch rules inside the task.
- **Execute TASK 1, then TASK 2, then TASK 3, then TASK 4, back to back. When one task is finished, start the next one immediately without waiting for me.** Stop only at the end of Task 4, or on a hard blocker after 3 different workarounds (log them all).
- Global rule from now on: **never use emojis anywhere in the app, its strings or its assets.** Use Material icons or custom-drawn icons only.

---

# TASK 1 — GAMEPLAY ENGINE OVERHAUL
(Selection clear + fixed pre-planted boards with no refill + strict dictionary + hint on the new model)

Do the sub-parts in this order, because each depends on the previous one.

## 1A. Strict dictionary: only real words that have a meaning

Problem: some entries in `words.txt` have no real meaning, and the app must not treat them as words, even if the player forms them.

- Rebuild the dictionary pipeline in `tool/`. The new single source of truth is: **a word is valid only if it has a genuine definition** from the offline source (WordNet, including derived forms found by lemmatization such as plurals, -ed, -ing, comparatives and irregular forms, each resolving to a real lemma with a real meaning).
- **Remove the neutral fallback** ("A valid English word.") entirely. No definition means the word is removed.
- Also remove: proper nouns that exist only as capitalized names, abbreviations/acronyms, single-letter-repeat junk, offensive words (keep `blocklist.txt`), and entries whose only sense is a "variant of" / "misspelling of" with no real meaning.
- Regenerate `assets/dictionary/words.txt` (3-8 letters) from only the words that pass. Keep the old file as `tool/words_before_cleanup.txt` and write every removed word to `docs/removed_words.txt` with the reason (no-definition, proper-noun, abbreviation, blocked).
- `Dictionary.contains(word)` and the trie must be built from the NEW filtered list only, so validity, hints, the solver and the live validity indicator all use the same list. Add a startup assertion (debug) that every word in the trie has a definition in the definitions store.
- Also compute a **word commonness score** (use frequency data available offline at build time, for example the Python `wordfreq` package or WordNet lemma counts) and store a `common` flag or rank per word in the asset. It is used by the generator in 1C to prefer familiar words. Any valid dictionary word is still accepted when the player types it.
- Write `docs/dictionary_coverage.md`: words before, words after, removed per reason, and confirmation that coverage is 100% (every remaining word has a real meaning).
- Migrate saved data: remove removed words from the Word Collection and from any in-progress save; handle gracefully if a saved found-word no longer exists.
- Tests: no word in the final list lacks a definition; a sample of known junk strings is rejected; a sample of common words and inflections is accepted; the definition lookup is under 10 ms.

## 1B. Selection change: tapping the first letter clears the whole selection

- If the player has a selection (one or more tiles) and taps the **first tile of the current path**, the **entire selection is cleared** at once (soft haptic + a quick fade-out of the path line). This works at any path length, including a single selected tile.
- Tapping the **last** tile still removes only that last tile (backtrack). Tapping a middle tile does nothing (soft blocked feedback).
- Dragging back onto the first tile does NOT clear (to avoid accidental clears); only a deliberate tap does. Keep the existing ✕/clear control in the word preview.
- Update `docs/GAME_LOGIC_SPEC.md` section 3, and add tests for each of these cases, including the case where the path has one tile (first = last = clear).

## 1C. New board model: planted words, no gravity, no refill, struck tiles stay

Replace the old "remove tiles, drop, refill with random letters" model completely.

**Concept**
- When a level starts, the engine builds the board so that **exactly the words needed to finish the level are hidden in the grid** as proper, connected paths, then fills the remaining cells with random filler letters. The player can always complete the level.
- When the player submits a valid word, its tiles are **NOT removed and NOT replaced**. They stay exactly where they are and become **struck**: letters remain visible, the tile is dimmed, a strike line draws across it (animated), it is no longer selectable, and it cannot be reused in later words. There is **no gravity, no refill, no spawn animation**. Remove all of that code, its tests and its animation paths.

**Generator (deterministic from the level seed, pure Dart, runs in an isolate)**
1. Work out `K`, the number of words that must be planted:
   - Words goal (`count`, `minLength`): `K = count`, each planted word is at least `minLength`.
   - Score goal: choose the smallest `K` for which `K` valid planted words reach the target score (using the real scoring function).
   - Combined goal: satisfy both.
2. Pick the `K` words from the strict dictionary: they must satisfy ALL active level rules, be unique, have no word as a prefix problem with each other, and prefer **common** words (use the commonness flag; fall back to less common only when necessary). Random but seeded.
3. Place them: for each word choose a **random contiguous path** in the free cells (a random self-avoiding walk that obeys the level's adjacency and path rules: 4-direction for no_diagonal, strictly downward for downward_only, strictly rightward for rightward_only, start on the edge for start_on_edge, and so on). Words never overlap. Paths should look natural and **not scattered**: consecutive letters are adjacent tiles. Use backtracking, and retry with the next seeded sub-attempt until all K words fit.
4. Fill the remaining cells with filler letters: seeded, weighted by English frequency, vowel ratio 30-45% across the board, caps on rare letters (Q J X Z at most 2), and obey `no_letter` (filler never contains a restricted letter, except at most 2 flavour tiles so the restricted look is visible). Filler may accidentally form extra words; that is allowed and good, as long as it doesn't make the level trivial (log the balance results).
5. Store the **planted solution** (`List<PlantedWord{word, path}>`) with the generated board. It is saved with the in-progress save and used by the hint.
6. Derive per-level move limits automatically (stop hand-tuning them in levels.json): `star3MaxMoves = K`, `star2MaxMoves = K + 1`, `maxMoves = K + slack` with slack 4 in chapter 1, 3 in chapters 2-3, 2 in chapters 4-5 (put it in `GameConfig`). If the player finds higher-scoring words and finishes in fewer moves than K, that is fine.
7. Verify with the solver at generation time that the goal is reachable; if not, retry with the next sub-seed.

**Dead-end handling (the player used tiles of a planted word in a different word)**
- After every submit, check whether the goal can still be reached with the free (unstruck) tiles and the moves left, using the solver (best-first search with a time budget; if the answer is "not provable either way", assume reachable).
- If it is provably unreachable, open a **"No way forward" modal** (not an instant fail): the message explains the goal can no longer be reached, with the actions **Undo last move** (if undos remain), **Restart**, **Level Select**. If no undo is possible the level counts as failed as usual.
- Level also fails when moves reach 0 without the goal.

**Helpers on the new model**
- **Undo:** restores the previous struck set, score, moves and found words (tiles un-strike with a reverse animation).
- **Shuffle:** it now only rearranges the **unstruck** tiles. Re-plant the remaining required words in the free cells if possible (try several seeded attempts); if the free cells are too fragmented to re-plant, fall back to a random permutation of the free letters that the solver confirms still allows the goal; if neither works, refuse with a short message and do not use a charge. Never moves or changes struck tiles. Keep the charge count (2 per level) and tests.
- **Hint (letter by letter, as in Change Request 1, now planted-aware):**
  - Target = the next planted word whose tiles are all still unstruck (prefer the one that matches the player's current partial selection). If the planted solution has been damaged by the player, ask the solver for the best remaining word that keeps the goal reachable.
  - Each press highlights exactly one more tile of the target (numbered badge), starting from the first tile, or only the next tile when the player already has a correct partial selection (even when only the last letter is left). Never auto-selects, never submits, never shows the whole word at once.
  - A dead-end selection gets the "tap the first letter to clear" or "tap the last tile to undo" message and no charge is used.
  - Charges, badge and disabled state exactly as in Change Request 1.
- **Live validity indicator:** keep the Change Request 1 states, but "possible continuation" and "dead end" now consider only **unstruck** neighbouring tiles. Struck tiles are never part of a path.

**UI and flow updates**
- Struck tile style in light and dark themes; strike animation (line draws across, tile fades to the struck style), word chips or a compact "Found words" strip is optional only if it fits without breaking the no-scroll layout.
- Onboarding page 3 and any copy that mentions gravity or tiles falling must be changed to the new idea ("Used letters stay struck out, so plan your words before you spend them"). Redraw that illustration with Flutter widgets (before and after grids: selected word gets struck).
- Home Continue card mini-grid shows the real planted board of the level.
- The in-progress save now stores: board, struck set, planted solution, found words, score, moves, helper charges, hint state and undo stack. Bump the save schema version and migrate or discard older saves safely.
- Update the Pause and Level Complete screens: they show moves used and the move thresholds for 3 and 2 stars.

**Tests (pure Dart + widget)**
- Generator: all K words are planted as valid contiguous paths under every rule type; determinism per seed; filler obeys restrictions; the goal is reachable for each of the (currently 30) levels and for 200 random seeds per rule combination.
- Submit pipeline: tiles become struck and stay; no tile ever moves; struck tiles can't be selected again.
- Undo and shuffle behaviours; dead-end detection and the "No way forward" flow.
- Hint: first press = first tile only; partial selection = next tile only; damaged solution fallback; no charge on dead-end message.
- Selection: first-tile tap clears, last-tile tap backtracks.
- Save and restore round-trip with struck tiles and planted solution.

---

# TASK 2 — LEVEL EXPANSION TO 5 CHAPTERS x 15 LEVELS + RULE DEMO ANIMATIONS

## 2A. Level content: 75 levels

Structure: **5 chapters, 15 levels each = 75 levels.** Levels unlock sequentially; each chapter unlocks when the previous chapter's last level (the boss) is completed. Level ids are global 1-75. Seeds: `seed = 1000 + levelId * 7919`.

**Chapters**
1. **Word Beginnings** (1-15): gentle start, basics.
2. **Twist Tinkerer** (16-30): single rules with real bite and the first two-rule levels.
3. **Rule Benders** (31-45): mostly two-rule combinations, boss with three.
4. **Mind Mazes** (46-60): the new path and letter-position rules.
5. **Twist Masters** (61-75): hardest combinations, final boss at level 75.

Each chapter's level 15 is a **boss level**, visually marked in Level Select (for example a crown or shield icon, not an emoji).

**Rule catalog (all implemented as `LevelRule` plugins, each with tests)**

| Rule id | Params | Behaviour |
|---|---|---|
| `no_letter` | 1-3 letters | Those letters are restricted and unusable |
| `min_length` | n | At least n letters |
| `max_length` | n | At most n letters |
| `exact_length` | n | Exactly n letters |
| `min_vowels` | n | At least n vowels |
| `max_vowels` | n | At most n vowels |
| `must_contain` | letter | Word contains that letter |
| `starts_with` | letter | Word starts with that letter |
| `ends_with` | letter | Word ends with that letter |
| `no_repeat_letters` | – | All letters in the word are different |
| `double_letter` | – | Word contains two identical letters in a row |
| `downward_only` | – | Each next tile is in a strictly lower row |
| `rightward_only` | – | Each next tile is in a strictly higher column |
| `no_diagonal` | – | 4-direction adjacency only |
| `start_on_edge` | – | First tile must be on the outer ring of the grid |

**Level design constraints (the agent writes the final table in `assets/levels/levels.json` and documents it in GAME_LOGIC_SPEC)**
- Every rule is introduced first in a **solo, easy level** with the Rule Intro, before it is combined with others. A different parameter (a new letter, a new number) counts as a new intro.
- Rules in the same level must be **mutually satisfiable**: write `RuleSet.isSatisfiable()` (checks no contradictions such as `exact_length 4` with `min_length 5`, and that the dictionary has enough words that pass all word-level constraints and that the path-level constraints can be planted on a 6x6 grid). Add a test that every level in the file is satisfiable and plantable.
- Difficulty ramps inside a chapter and across chapters through: number and type of rules, goal size, and the number of words K to plant (approximately: chapter 1 uses 3-5, chapter 2 uses 4-6, chapter 3 uses 5-7, chapter 4 uses 5-8, chapter 5 uses 6-9). Mix goal types: Score, Words, Combined.
- Use `max_length` and `exact_length` carefully together with downward/rightward rules (a 6x6 grid bounds the length).
- Chapter 4 introduces `starts_with`, `ends_with`, `max_length`, `no_repeat_letters`, `rightward_only`, `max_vowels`. Chapter 5 introduces `double_letter`, `start_on_edge`, then triples and the final boss.
- Level names or a short flavour title per chapter are optional; chapter titles and descriptions must exist for Level Select.

**Level Select UI (re-fetch the Stitch screen)**
- Show 5 chapter sections with their headers, completed-count, progress bar, and locked-chapter cards, with smooth scrolling and the current level scrolled into view.
- Boss levels visually distinct; locked chapters show what is needed to unlock.
- Performance: lazy sliver layout, no jank with 75 tiles.

**Persistence/migration**
- Keep existing progress where the level id still exists; clamp `highestUnlockedLevel`; chapter data derived from level ids; no crash if the old save had only 30 levels. Bump the schema version.
- Update the Home Continue card, stats, and "all levels complete" handling (the Next Level button on level 75 leads to Level Select with a completion message).

**Balance**
- Extend the balance simulation (greedy bot) to all 75 levels using the Task 1 generator: report the completion rate and moves used per level. Targets: bot completes >= 90% in chapter 1 and >= 70% in chapter 5, and the goal is not reachable in fewer than K-1 moves by the bot. Log the final table.

## 2B. Rule Intro: proper animated demonstrations for every rule, with multi-rule support

Rebuild the Rule Intro modal so it **shows how each rule works with a looping animation**, not just text.

**Reusable component:** `RuleDemo` (one per rule type, registered next to the rule class so a new rule must provide a demo). It is built only with Flutter widgets (reuse `LetterTile`), small mini-grid (about 4x4 or 5x4), an animated touch cursor (hand/finger icon), and caption text that changes in sync. Loop length about 4-6 seconds, light on the CPU, and no raster assets.

**Each demo shows an ALLOWED attempt and a NOT-ALLOWED attempt**, ending in the clear result chip (green check "Allowed" / red close "Not allowed") and the same shake/feedback the game uses. Example words must be chosen deterministically from the strict dictionary for the rule's actual parameters (never hardcode words that could violate a parameter). Per rule:
- `no_letter`: the restricted letter tiles dim and get a ban icon; the cursor tries to tap one and it bounces back with a blocked cue; then a word without it is spelled and accepted.
- `min_length` / `max_length` / `exact_length`: a length counter ticks up while the cursor spells; too short or too long turns red, the right length turns green.
- `min_vowels` / `max_vowels`: vowel tiles pulse and a vowel counter shows the count against the limit.
- `must_contain` / `starts_with` / `ends_with`: the required letter glows in its position (first, last or anywhere); a word without it is rejected, a word with it accepted.
- `no_repeat_letters`: a repeated letter pair flashes red; an all-different word is accepted.
- `double_letter`: the two equal letters highlight together with a link icon; a word without a double is rejected.
- `downward_only` / `rightward_only`: an arrow shows the allowed direction; the cursor tries the opposite way and is stopped; then follows the allowed direction.
- `no_diagonal`: the cursor tries a diagonal step, which is blocked with a cross over the diagonal; an orthogonal path is accepted.
- `start_on_edge`: the outer ring glows; the cursor tries to start in the middle (blocked), then from the edge (accepted).

**Multiple rules in one level**
- The Rule Intro becomes a **stepper** (pages with progress dots, Next and Back, swipe, and always a visible Skip): one page per rule that is **new to the player** (not yet in `seenRuleIntros`, keyed by rule id + parameters), followed by a final **"All rules in this level"** page that lists every active rule as a chip and runs a combined demo (one word that satisfies all rules is accepted, and one that breaks a single named rule is rejected with the rule's name highlighted).
- If the level has multiple rules but all were seen before, show only the combined summary page.
- The primary action (`GOT IT, LET'S PLAY`) is available on the last page; Skip jumps to it. Mark every shown rule as seen on completion of the stepper.
- The Game Screen rule banner supports multiple rules: compact chips that fit in at most two lines without layout shift, and tapping the info icon reopens the same stepper (all rules, replayable at any time).
- Respect reduced-motion settings (`MediaQuery.disableAnimations`): show static annotated frames instead of loops.

**Tests:** each rule demo builds, plays one loop and ends without exceptions or overflow in light and dark at 360x640 and 412x915; the example words satisfy/violate the rule as claimed (assert using the real rule objects); the stepper shows the right pages for new, seen and mixed rule sets.

---

# TASK 3 — REMOVE "COMING SOON" + DAILY CHALLENGE (NO BACKEND)

## 3A. Remove every "Coming Soon" label

- Search the entire app (UI strings, widgets, docs shown in-app, tests) and remove the label and any disabled "coming soon" state.
- Every entry point that remains must open a real, working feature. The **Daily Challenge** and **Word Collection** are real now. For **Achievements** (still not built): remove its card and entry from Home's quick access (do not leave a dead or labelled placeholder) and log the decision. Update the Home layout so it looks complete without it (for example Daily Challenge and Collection get the space).
- Update `docs/DESIGN_SPEC.md` notes, README and tests accordingly.

## 3B. Daily Challenge: design through Stitch, then build

**Stitch (do this first):**
- Use the Stitch MCP to **create the Daily Challenge screen in the existing TwistWord project, using the project's existing design system and tokens**, in light and dark if the MCP supports it. Discover the tool names first; do not guess. If a tool to generate a screen from a text prompt exists, use the brief below. Download the screenshot and code to `docs/stitch/` and add it to `SCREEN_INDEX.md`. If the MCP cannot generate screens, build it from the existing tokens and shared widgets so it matches the other screens, and log the issue.
- Brief for the Stitch prompt: *"Daily Challenge screen for the TwistWord mobile word game. Coral, peach and navy palette, rounded cards, same style as the Home and Level Select screens. Header with back button and title Daily Challenge. Today's date card with the day's rule chips and a goal summary and a large PLAY or RESUME button. Streak card with a flame icon, current streak and best streak. A countdown 'Next challenge in HH:MM:SS'. A monthly calendar showing completed days with a check icon, missed days muted, today highlighted, month navigation arrows. A stats row: total completed, best streak, best score. A completed-today state showing the check, stars earned and coins gained. No emojis, icons only."*
- Also generate or derive the **Daily completed** variant of Level Complete and the Home **Daily Challenge card** states (not played, in progress, completed).

**Daily puzzle generation (fully offline, deterministic, same puzzle for every player on the same date):**
- `dateKey` = device local date `yyyy-MM-dd`. `seed` = stable FNV-1a (or similar fixed algorithm, never Dart `hashCode`, never `Random`) of `"twistword-daily-v1|" + dateKey + "|" + dictionaryVersion`. Use only the engine's own seeded PRNG and sorted/ordered iteration so the result is identical on every device and OS. Add a constant `dictionaryVersion` that changes whenever `words.txt` changes.
- Difficulty by weekday (derive from the date): Monday-Tuesday easy (1 rule, K 3-4), Wednesday-Thursday medium (1-2 rules, K 4-5), Friday-Saturday hard (2 rules, K 5-6), Sunday special (2-3 rules, K 6-7, bigger goal). Rules and goal are chosen by the seeded PRNG from the catalog and must pass `RuleSet.isSatisfiable()` and the generator; if a draw fails, deterministically move to the next sub-seed.
- It uses the same Task 1 generator (planted words, struck tiles, no refill), the same Game Screen (daily mode: header shows "Daily Challenge" and the date), the same Rule Intro stepper when rules are new, hints, undo and shuffle.
- Add a test that fixed dates produce fixed boards (store expected board hashes for 14 dates), and that 365 consecutive dates all generate valid, solvable puzzles.

**Tracking (local storage, schema bump with migration):**
- `daily`: `history` map `dateKey -> {status: completed|failed|inProgress, stars, score, movesUsed, completedAt}`, `currentStreak`, `bestStreak`, `totalCompleted`, `bestScore`, `lastCompletedDate`, `maxDateSeen`.
- Rules: unlimited retries on today's puzzle until completed; completion sets the day to completed once (stars and coins counted once). Streak: completing today extends the streak if yesterday was completed, otherwise starts at 1; a missed day resets the streak to 0 when the app next opens (show a gentle "Streak ended" note). Failing does not break the streak while the day is still running.
- Rewards: coins `20 + 5 * min(streak, 7)` for the first completion of the day. Daily stars are shown but do not change the level-progress star total.
- Today's challenge only is playable; past days appear in the calendar as completed or missed (read-only).
- **In-progress daily game** is saved separately and resumable like a normal level; if the date changes while the app was closed, the old unfinished game is discarded and today's new challenge is offered.
- **Clock handling:** keep `maxDateSeen`; if the device date is earlier than it (clock rolled back), do not allow re-claiming rewards or changing past results; show today's puzzle for `maxDateSeen` or block rewards, and log the choice in the DECISIONS table. Handle midnight rollover while the app is open (a timer plus an app-resume check refreshes the Home card and countdown; a game already started on the old date can be finished for that date).
- Countdown to the next challenge uses local midnight and updates every second only while the screen is visible.

**Screens and flow**
- Daily Challenge screen (route `/daily`), reachable from the Home Daily Challenge card and the quick access. States: not started (PLAY), in progress (RESUME), completed (check, stars, coins, countdown, calendar).
- Home Daily card shows the real state, streak and countdown, using a flame icon (`Icons.local_fire_department`), never an emoji.
- Daily Level Complete variant: stars, score, moves used, coins gained, streak (with animation), next-challenge countdown, buttons Back to Daily and Home. Daily Level Failed variant: encouraging text, TRY AGAIN, Back to Daily.
- Pause modal in daily mode: Resume, Restart, Quit (no "Level Select").
- Calendar: month navigation limited to months with history (and the current month), correct for different month lengths and weekday offsets.

**Tests:** puzzle determinism, weekday difficulty mapping, streak logic with a fake clock (consecutive days, a gap, clock rollback, midnight rollover, month boundary, leap day), reward payout once per day, persistence round-trip and migration, resume across restarts, calendar generation, widget tests for the three Home card states and the Daily screen in light and dark.

---

# TASK 4 — REMOVE ALL EMOJIS + FINAL REGRESSION, DOCS AND RELEASE BUILD

## 4A. Replace every emoji with proper icons

- Search the whole repository (Dart files, `strings` files, JSON assets such as levels and tips, markdown shown in the app, test fixtures, Stitch-derived code, onboarding copy, Level Complete/Failed text, tips) for emoji and pictographic symbols (emoji ranges, plus symbols such as star, check, cross, arrow and warning dingbats that render as glyphs). Replace each with a suitable Material icon or a custom-drawn icon (`CustomPainter` or composed widgets) using theme colors, correct sizes and semantic labels.
- Examples: stars use a star icon widget (filled gold or muted outline), streak uses `Icons.local_fire_department`, hints use `Icons.lightbulb`, success uses `Icons.check_circle`, errors use `Icons.cancel`, locks use `Icons.lock`, rewards use a coin icon, trophy/boss uses `Icons.emoji_events` or a shield or crown icon, settings gear, volume, speaker, and so on.
- Make an `AppIcons` class mapping app concepts to icons so usage is consistent.
- Add a **test that scans `lib/`, `assets/` and `test/` for emoji and pictographic characters and fails if any are found** (an allow-list may exist for none). Also add this rule to AGENTS.md ("no emojis, use icons").
- Check that no emoji is introduced via copy in the dictionary definitions or any generated text; strip them from the data if found.

## 4B. Final regression and consistency pass

- Walk through every flow end to end (fresh install, onboarding, Home, Level Select with 5 chapters, Rule Intro stepper for single and multiple rules, Game Screen with the new struck-tile board, hint letter-by-letter, undo, shuffle, pause, complete, failed, "No way forward" modal, Word Collection with the strict dictionary, Daily Challenge states, Settings and TTS, background music, resume after kill, reset progress). Fix every defect found and log them.
- Re-run: all unit/widget/integration tests, the balance simulation for 75 levels, the daily generator for 365 dates, the emoji scan, `flutter analyze` (0 issues), the offline check (airplane mode, no network permission needed), the performance checks (cold start, dictionary load, level generation time in an isolate under about 300 ms on a mid-range device, memory) and the multi-size and light/dark audits.
- Confirm there is no leftover code for gravity, refill, "coming soon" or the old star-percentage logic, and no dead files or unused assets.
- Update docs: `README.md`, `docs/GAME_LOGIC_SPEC.md` (new board model, hint, selection, rules catalog, 75-level plan, daily challenge, star thresholds), `docs/DESIGN_SPEC.md` notes, `docs/TASKS.md`, and the MVP criteria table in `docs/WORK_LOG.md` (re-verify the 13 criteria plus: strict dictionary, planted boards, 75 levels, daily challenge, no emojis).
- Build `flutter build apk --release` (and `flutter build appbundle --release` if signing is configured) and record the output path and size in the work log.
- Finish with the `PROJECT COMPLETE (CR2)` log entry and one short final message (max 8 lines).
