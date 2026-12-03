# TwistWord – Game UI/UX Design Specification

## 1. Project Overview

**Game Name:** TwistWord

**Tagline:** Words. Rules. Twists.

**Genre:** Strategic Word Puzzle / Logic Game

**Platform:** Android (Flutter + Flame)

**Game Type:** Single-player, offline-first mobile game.

### Core Concept

TwistWord is a strategic word puzzle game where players form words using letters arranged in a grid.

However, there is a twist: every level introduces a special rule that changes how players interact with the grid.

Examples:
- No letter E.
- Words must go downward only.
- Use at least one vowel.
- Words must contain exactly five letters.
- Diagonal connections are prohibited.

Players must form valid words, earn points, and complete the level objective before running out of moves.

### Core Gameplay Loop

1. Enter a level and understand its special rule.
2. Observe the letter grid and level objective.
3. Select adjacent letters to form a valid word.
4. Submit the word.
5. Used letters disappear.
6. Remaining letters fall downward due to gravity.
7. The score and remaining moves update.
8. Complete the target objective to earn stars.
9. Unlock the next level.

### Game Objectives

Depending on the level:
- Reach a target score.
- Find a specified number of words.
- Complete a combination of word-based objectives.

### Progression

- Levels are divided into chapters.
- New rules are introduced progressively.
- Players earn 1–3 stars per level.
- Completed levels remain unlocked.
- Future levels introduce more challenging rule combinations.

---

# 2. Visual Identity & Design System

## Selected Color Palette

**Palette:** Coral + Peach + Navy

The overall personality should be:
- Playful
- Modern
- Premium
- Friendly
- Intelligent
- Comfortable for extended gameplay

### Light Theme

| Element | Hex |
|---|---|
| Main Background | #FFF8F1 |
| Primary | #FF6B5E |
| Secondary | #FFA45B |
| Accent | #263859 |
| Card Background | #FFFFFF |
| Supporting Background | #FFE9D6 |
| Main Text | #202B42 |
| Muted Text | #92909A |
| Success | #22A06B |
| Error | #E85B5B |
| Star / Reward | #FBBF24 |

### Dark Theme

| Element | Hex |
|---|---|
| Main Background | #17191C |
| Primary | #FF796E |
| Secondary | #FFA45B |
| Accent | #F4F5EF |
| Card Background | #24282D |
| Supporting Background | #30353C |
| Main Text | #F8FAFC |
| Muted Text | #92999F |
| Success | #4ADE80 |
| Error | #F87171 |
| Star / Reward | #FBBF24 |

### Color Usage

- Coral: Primary buttons, selected tiles, important actions.
- Navy: Structure, headings, navigation and important information.
- Peach: Supporting cards and highlights.
- Green: Successful word submissions and positive feedback.
- Red: Invalid words and error feedback.
- Gold: Stars, achievements and rewards.

### Theme Requirements

- Both themes must have identical layouts.
- Theme switching happens through Settings.
- Support Light, Dark and System modes.
- Theme selection must apply globally.
- No separate theme-selection screen.

### General UI Guidelines

- Mobile-first portrait design.
- Reference resolution: 390 × 844.
- Rounded cards and moderately rounded letter tiles.
- Modern, rounded sans-serif typography.
- Subtle shadows and depth.
- Clean spacing and consistent component sizes.
- Avoid excessive gradients and glassmorphism.
- Avoid unnecessary 3D illustrations.
- Prioritize functionality and readability.

---

# 3. MVP Screens – Detailed Specification

## SCREEN 01: Splash Screen

**Purpose:** Introduce TwistWord and initialize the game.

### Components
- TwistWord logo.
- Floating letter tiles.
- Subtle tile movement animation.
- Tagline: "Words. Rules. Twists."
- Loading indicator.

### Visual Concept
The logo is positioned centrally, surrounded by a few floating letter tiles.

The tiles communicate the game's word-forming and rearranging mechanics.

### Functionality
- Initialize the local dictionary.
- Load saved game progress.
- Initialize game settings.
- Navigate to onboarding on first launch.
- Otherwise navigate directly to Home.

Expected duration: Approximately 1–2 seconds under normal conditions, without unnecessarily delaying navigation.

---

## SCREEN 02: Onboarding / How to Play

**Purpose:** Explain the fundamental gameplay mechanics to new players.

### Structure
Three swipeable onboarding pages.

### Page 1: Build Your Words
Title: "Build Your Words"

Description:
"Connect letters, discover words, and turn every move into points."

Illustration:
- 4×4 letter grid.
- Highlight connected letters spelling STAR.
- Display selected word preview.

### Page 2: Rules Change Everything
Title: "Rules Change Everything"

Description:
"Every level brings a new challenge. Think carefully and adapt your strategy."

Illustration:
- Letter grid.
- Rule banner: NO LETTER E.
- Disabled E tiles.
- Rule-related visual indicator.

### Page 3: Watch the Board Shift
Title: "Every Move Changes the Board"

Description:
"Used letters disappear, new spaces open up, and the remaining tiles fall into place."

Illustration:
- Before-and-after letter grids.
- Selected letters disappearing.
- Remaining tiles falling downward.
- Directional arrows explaining gravity.

### Components
- TwistWord logo.
- Three pagination indicators.
- Skip button.
- Next button.
- Final button: Let's Play.

### Functionality
- Swipe between pages.
- Skip onboarding.
- Mark onboarding as completed.
- Navigate to Home.

---

## SCREEN 03: Home / Main Menu

**Purpose:** Main entry point for the game.

### Components

1. Header
   - TwistWord logo.
   - Star currency indicator.
   - Coin counter.
   - Settings icon.

2. Welcome Section
   - Heading: "Ready for a twist?"
   - Subtitle: "Your next word challenge awaits."
   - Decorative letter tiles.

3. Continue Playing Card
   - Current level.
   - Level progress.
   - Earned stars.
   - Miniature letter grid.
   - Primary button: PLAY NOW.

4. Daily Challenge Card
   - Daily Challenge heading.
   - Short description.
   - Calendar icon.
   - Initially optional/future feature.

5. Quick Access
   - Word Collection.
   - Achievements.

6. Bottom Navigation
   - Home.
   - Levels.
   - Collection.
   - Settings.

### Functionality
- Continue the last unlocked level.
- Display player progress.
- Navigate to Level Select.
- Navigate to Settings.
- Show future features as unavailable or coming soon.

---

## SCREEN 04: Level Select

**Purpose:** Display level progression and allow players to select unlocked levels.

### Components

1. Header
   - Back button.
   - Title: Choose Your Level.
   - Total stars.

2. Chapter Information
   - Chapter 1: Word Beginnings.
   - Chapter description.
   - Completed levels count.
   - Progress bar.

3. Level Grid
   - Three-column grid.
   - Scrollable layout.
   - Level numbers.
   - Earned star ratings.
   - Lock icons.

### Level States

Completed:
- Shows level number.
- Displays earned stars.
- Visually indicates completion.

Current:
- Prominent coral highlight.
- Clearly identifies the next playable level.

Locked:
- Muted appearance.
- Lock icon.
- Cannot be selected.

4. Chapter Progression
   - Upcoming chapter indicators.
   - Locked chapter information.

5. Bottom Navigation
   - Home.
   - Levels.
   - Collection.
   - Settings.

### Functionality
- Open unlocked levels.
- Display completion status.
- Display star ratings.
- Preserve progress.
- Prevent access to locked levels.

---

## SCREEN 05: Rule Intro Popup

**Purpose:** Introduce a new gameplay rule before starting a level.

### Design
A centered modal displayed over the Level Select screen.

### Components

1. Header
   - Level number.
   - Heading: A New Twist!
   - Subtitle.

2. Rule Illustration
   - Miniature letter grid.
   - Highlighted letters.
   - Restricted letter indication.

3. Rule Card
   - Label: YOUR NEW RULE.
   - Main rule: NO LETTER E.
   - Explanation of the restriction.

4. Example Section
   - Valid example: STAR.
   - Invalid example: TREE.
   - Allowed / Not Allowed indicators.

5. Actions
   - Primary: GOT IT, LET'S PLAY.
   - Secondary: Back to Levels.

### Functionality
- Display when a level introduces a new rule.
- Explain the rule.
- Start gameplay after confirmation.
- Return to Level Select.

This should be implemented as a reusable modal component rather than a separate full-screen route.

---

## SCREEN 06: Game Screen

**Purpose:** Main gameplay interface.

This is the most important screen in TwistWord.

### Components

1. Top Header
   - Pause button.
   - Level number.
   - Three-star progress indicator.

2. Rule Banner
   - Current rule label.
   - Rule name.
   - Example: NO LETTER E.

3. Score and Goal
   - Current score.
   - Target score.
   - Progress bar.
   - Remaining moves.

Example:
87 / 150 points.
6 moves left.

4. Letter Grid
   - 6×6 letter grid.
   - 36 letter tiles.
   - Uppercase letters.
   - Consistent tile dimensions.
   - Rounded square tiles.
   - Subtle shadows.

5. Current Word Preview
   - Label: YOUR WORD.
   - Selected letters.
   - Current word.
   - Potential score.
   - Submit button.

6. Action Controls
   - Hint.
   - Shuffle.
   - Undo.

7. Feedback
   - Successful word feedback.
   - Invalid word feedback.
   - Points earned.
   - Tile movement feedback.

### Tile Interaction States

| State | Appearance |
|---|---|
| Normal | White / Dark Gray |
| Selected | Coral |
| Valid | Green Feedback |
| Invalid | Red Feedback |
| Restricted | Muted |
| Special | Peach Highlight |

### Core Interactions

- Select adjacent letters.
- Display selected letters in order.
- Prevent invalid selections.
- Validate words against the local dictionary.
- Calculate word score.
- Submit valid words.
- Remove used letters.
- Apply gravity to remaining tiles.
- Generate replacement letters where required.
- Update score.
- Decrease remaining moves.
- Check level completion or failure.

### Important Layout Requirement

The complete gameplay interface must fit on a standard mobile screen without scrolling.

The letter grid should receive the highest visual priority.

---

## SCREEN 07: Pause Popup

**Purpose:** Temporarily pause gameplay.

### Design
Centered modal overlay on the existing gameplay screen.

### Components

1. Header
   - Pause icon.
   - Heading: Game Paused.
   - Subtitle: Take your time. Your puzzle is waiting!

2. Game Summary
   - Level number.
   - Current score.
   - Remaining moves.
   - Star indicators.

3. Primary Action
   - RESUME GAME.

4. Secondary Actions
   - Restart Level.
   - Settings.

5. Exit Action
   - Quit to Level Select.

### Functionality
- Pause gameplay.
- Resume gameplay.
- Restart current level.
- Open Settings.
- Return to Level Select.
- Confirm destructive actions when necessary.

Implement as a reusable modal.

---

## SCREEN 08: Level Complete

**Purpose:** Celebrate successful completion and reward players.

### Components

1. Celebration Header
   - Heading: Level Complete!
   - Subtitle: Amazing! You cracked the twist.
   - Small celebratory effects.

2. Star Rewards
   - Three large star indicators.
   - Earned stars in gold.
   - Unearned stars in muted gray.

3. Score Summary Card
   - Level number.
   - Final score.
   - Target score.
   - Words found.
   - Remaining moves.
   - Best word (optional).

4. Rewards
   - Stars earned.
   - Coins, if implemented.

5. Action Buttons
   - NEXT LEVEL.
   - REPLAY LEVEL.
   - LEVEL SELECT.

### Functionality
- Calculate earned stars.
- Save level completion.
- Update total stars.
- Unlock the next level.
- Save best score.
- Navigate to the next level or replay.

---

## SCREEN 09: Level Failed

**Purpose:** Encourage players to retry after failing a level.

### Components

1. Header
   - Heading: Almost There!
   - Encouraging subtitle.
   - Small letter-tile illustration.

2. Failure Indicator
   - Incomplete progress indicator.
   - Final score.
   - Target score.
   - Target not reached label.

3. Performance Summary
   - Level number.
   - Final score.
   - Target score.
   - Words found.
   - Moves used.
   - Stars earned.

4. Encouragement Card
   - Heading: Try a different strategy!
   - Message: Look for longer words and make every move count.
   - Lightbulb icon.

5. Actions
   - TRY AGAIN.
   - LEVEL SELECT.
   - Optional GET A HINT.

### Functionality
- Detect level failure.
- Display performance information.
- Retry the same level.
- Return to Level Select.
- Preserve previously earned progress.

The failure experience should feel encouraging rather than punishing.

---

## SCREEN 10: Settings

**Purpose:** Manage game preferences and application settings.

### Components

1. Header
   - Back button.
   - Settings title.
   - Subtitle: Make the game yours.

2. Sound & Feedback
   - Sound Effects toggle.
   - Background Music toggle.
   - Vibration toggle.

3. Appearance
   - Light theme.
   - Dark theme.
   - System theme.

4. Gameplay
   - Show Word Definitions toggle.
   - Confirm Before Restarting toggle.

5. Data & Progress
   - Reset Game Progress.
   - Confirmation dialog before resetting.

6. About
   - TwistWord logo.
   - Version 1.0.0.
   - Game description.
   - Privacy Policy.
   - Terms of Service.
   - Credits.

7. Bottom Navigation
   - Home.
   - Levels.
   - Collection.
   - Settings.

### Functionality
- Persist settings locally.
- Apply theme globally.
- Control sound effects.
- Control background music.
- Control vibration.
- Reset game progress after confirmation.
- Display application information.

---

# 4. Navigation Architecture

Splash
  |
  |-- First Launch --> Onboarding --> Home
  |
  |-- Returning User ----------------> Home

Home
  |
  |-- Play --> Level Select
  |               |
  |               |-- Select Level
  |                       |
  |                       |-- New Rule --> Rule Intro Popup
  |                       |                    |
  |                       |                    --> Game Screen
  |                       |
  |                       |-- Existing Rule --> Game Screen
  |
  |-- Settings --> Settings
  |
  |-- Collection --> Not part of initial MVP functionality

Game Screen
  |
  |-- Pause --> Pause Popup
  |               |
  |               |-- Resume --> Game Screen
  |               |-- Restart --> Game Screen
  |               |-- Settings --> Settings
  |               |-- Quit --> Level Select
  |
  |-- Successful Completion --> Level Complete
  |                               |
  |                               |-- Next Level
  |                               |-- Replay
  |                               |-- Level Select
  |
  |-- Failed --> Level Failed
                  |
                  |-- Retry
                  |-- Level Select

---

# 5. Technical Direction

### Framework
- Flutter.
- Flame for game mechanics where appropriate.
- Dart.

### Architecture
- Modular Flutter application.
- Reusable UI components.
- Centralized theme management.
- Separate game logic and UI.
- Local persistence.

### Offline-First Requirements

The initial MVP should work completely offline.

No backend or cloud database is required.

Use local storage for:
- Player progress.
- Unlocked levels.
- Earned stars.
- Best scores.
- Game settings.
- Onboarding completion.

### Core Game Systems

1. Letter Grid Generator.
2. Local Dictionary Validator.
3. Word Selection System.
4. Adjacency Validation.
5. Special Rule Engine.
6. Word Scoring System.
7. Gravity / Tile Drop System.
8. Replacement Letter Generator.
9. Move Counter.
10. Level Progression Manager.
11. Star Calculation System.
12. Save / Load Progress System.

### Suggested Code Organization

lib/
  main.dart

  app/
    app.dart
    routes.dart

  core/
    theme/
      app_theme.dart
      light_theme.dart
      dark_theme.dart
      colors.dart
    constants/
    storage/

  features/
    splash/
    onboarding/
    home/
    level_select/
    rule_intro/
    gameplay/
      models/
      engine/
      widgets/
    pause/
    level_complete/
    level_failed/
    settings/

  shared/
    widgets/
      letter_tile.dart
      primary_button.dart
      secondary_button.dart
      game_card.dart
      modal_container.dart

assets/
  fonts/
  images/
  icons/
  audio/
  dictionary/

---

# 6. Development Priority

### Phase 1 – Visual Design
- Complete all 10 MVP screens in Google Stitch.
- Establish reusable components.
- Finalize light and dark themes.
- Ensure consistent spacing and typography.

### Phase 2 – Flutter Foundation
- Create Flutter project.
- Implement routing.
- Implement theme management.
- Implement reusable widgets.
- Implement local persistence.

### Phase 3 – Core Gameplay
- Build letter grid.
- Implement letter selection.
- Implement word validation.
- Implement special rules.
- Implement scoring.
- Implement gravity and tile replacement.
- Implement level objectives.

### Phase 4 – Game Flow
- Connect Level Select to Gameplay.
- Implement Rule Intro.
- Implement Pause.
- Implement Level Complete.
- Implement Level Failed.
- Save player progress.

### Phase 5 – Polish
- Add tile animations.
- Add sound effects.
- Add vibration feedback.
- Optimize performance.
- Test different screen sizes.
- Test light and dark themes.
- Test offline functionality.

---

# 7. MVP Completion Criteria

TwistWord MVP is considered playable when:

1. A new player can launch the game and complete onboarding.
2. Players can select and unlock levels.
3. Every level can introduce a different gameplay rule.
4. Players can select adjacent letters and form words.
5. Invalid words and rule violations are handled correctly.
6. Valid words update scores and consume moves.
7. Used tiles disappear and remaining tiles fall correctly.
8. Players can use Hint, Shuffle, and Undo.
9. Levels can be completed or failed.
10. Progress is saved locally.
11. Pause, restart, and resume work correctly.
12. Light and dark themes work throughout the application.
13. The complete MVP works without an internet connection.

**Final Product Identity:**

TwistWord is an offline-first, single-player strategic word puzzle game where every level changes the rules, every word changes the board, and every move requires a little more thinking.