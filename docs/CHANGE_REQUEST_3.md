# CHANGE REQUEST #3 — REWARDED-AD HINTS, LEGAL PAGES, DAILY NAMING, RULE-DEMO LETTERS, AUDIT

## Runner rules (apply to everything below)

- Follow AGENTS.md, with the amendments in section 0. No questions to me, no per-task chat summaries. Report only in `docs/WORK_LOG.md`.
- Add all items to `docs/TASKS.md` under **"PHASE 8 — CHANGE REQUEST #3"** as tasks and sub-tasks. Tick them when done. One git commit per sub-task.
- **DO NOT BUILD.** Never run `flutter build apk`, `flutter build appbundle`, `flutter build ios`, `gradlew assemble*` or any release/debug packaging command in this change request. Verification is limited to: `dart format .`, `flutter analyze` (0 issues), `flutter test` (all pass), and careful manual review of native files against the official docs. I will build and test on my phone myself. Anything that can only be proven by a real build goes into the "First build verification" list in `docs/ADMOB_SETUP.md` (see Task 4).
- Re-read the existing code of every area before editing it. Keep all earlier behaviour (Change Requests 1 and 2) intact.
- Execute TASK 1, 2, 3, 4 in order, continuously, without waiting for me. Stop only after Task 4 or on a hard blocker after 3 workarounds (log them).
- No emojis anywhere. Use Material icons.

## 0. AGENTS.md amendments (do first, and log them)

- The old rule "no ads / no online dependencies" is replaced by: **the only online feature is the opt-in rewarded ad (Google AdMob via `google_mobile_ads`) plus the consent form it needs. All gameplay, dictionary, meanings, collection, daily challenge and TTS must keep working fully offline.** No Firebase, no analytics, no other network calls.
- Update README, `docs/DESIGN_SPEC.md` notes and any earlier "offline audit" tests/docs that assert there is no INTERNET permission. The app now needs the `INTERNET` and `ACCESS_NETWORK_STATE` permissions (and the AD_ID permission, see Task 1), and its offline promise becomes "everything works offline except watching an ad for extra hints".

---

# TASK 1 — REWARDED-AD HINT SYSTEM

## 1A. Read the official docs first
Before writing code, read the current official guides (fetch them, do not rely on memory) for: Google Mobile Ads Flutter plugin setup, rewarded ads, and the User Messaging Platform (UMP) consent APIs for Flutter. Verify the current plugin version and its minimum requirements (Flutter, Dart, Android minSdk and compileSdk). Check `flutter --version`; if the installed Flutter is below the plugin's minimum, pick the newest plugin version that supports it and log the decision. Use only API symbols that exist in the pinned version.

## 1B. Hint economy (all numbers in `GameConfig`, tunable)
- `freeHintsPerLevel = 3` (replaces the previous value; update CR1 hint tests). Applies to normal levels AND the daily challenge.
- `hintsPerRewardedAd = 3`.
- `maxAdRefillsPerLevel = 3` (per level attempt; resets on Restart/Retry and for a new level; for the daily challenge it resets per attempt).
- One hint charge is used per hint press that reveals a tile (existing letter-by-letter behaviour stays).
- Persist `hintsLeft` and `adRefillsUsed` in the in-progress save (schema bump with safe migration), so killing the app cannot be used to exploit or lose hints.
- Add `stats.adsWatched` (local counter only).

## 1C. Ad service architecture
- Create `core/ads/`:
  - `ad_config.dart`: environment-aware IDs. **In debug/profile builds ALWAYS use Google's official test ad unit IDs, ignoring any configured live IDs.** In release builds read the live rewarded ad unit ID from `String.fromEnvironment('ADMOB_REWARDED_ANDROID')`; if empty, ads are disabled (the hint button explains "Hint refills are unavailable right now") and a debug-visible warning is logged. Never hardcode live IDs in source. A `kAdsEnabled` master switch also exists.
  - `rewarded_ad_service.dart`: an abstract `RewardedAdService` interface (`initialize`, `preload`, `isReady`, `show` returning an outcome enum: `rewarded`, `dismissedEarly`, `notReady`, `failedToShow`, `adsDisabled`) with a Google implementation and a **fake implementation for tests**. The game, controllers and widgets depend only on the interface; only the Google implementation imports `google_mobile_ads`.
  - `consent_service.dart`: UMP wrapper (see 1F).
  - `network_status_service.dart`: wraps `connectivity_plus` (add the package). Exposes a stream and the current state. Remember it only says whether a network interface is up; the real truth is whether an ad load succeeds, so use both.
  - `hint_ad_controller.dart` (Riverpod): the state machine in 1D.
- Initialize the Mobile Ads SDK **after the splash, without blocking the UI or navigation** and only after consent allows requesting ads. If initialization fails, the game continues normally.
- Ad request configuration: not child-directed, not under-age-of-consent, max ad content rating `G` or the strictest sensible value for a family-friendly word game; support optional test device IDs from `String.fromEnvironment('ADMOB_TEST_DEVICE_ID')`.
- Only the opt-in **rewarded** format is used. No banners, no interstitials, no app-open ads.

## 1D. Hint button behaviour (state machine)

Show the hint button's state with icons (never emojis), a count badge when hints exist, and the **ad icon (for example `Icons.smart_display_rounded`) replacing the count badge** when hints are 0:

| Situation | Behaviour |
|---|---|
| Hints > 0 | Normal hint with the count badge |
| Hints = 0, refills left, ad ready | Ad icon, enabled. Tap: show the rewarded ad |
| Hints = 0, ad loading | Ad icon with a small progress indicator. Tap shows "Loading ad..." and shows the ad as soon as it is ready (timeout 8 s, then a friendly retry message) |
| Hints = 0, **offline** | Ad icon with a wifi-off style overlay. Tap shows a snackbar/toast: "No internet connection. Connect to watch a short ad for more hints." |
| Hints = 0, online but load failed / no fill | Tap triggers a fresh load attempt with a spinner, then "Ad isn't ready yet. Please try again in a moment." |
| Hints = 0, refill cap reached | Button disabled; tap shows "You've used all hint refills for this level." |
| Ads disabled (config empty / SDK failed) | Button disabled; message "Hint refills are unavailable right now." |

Rules:
- When the ad is **rewarded** (the user-earned-reward callback fired), add `hintsPerRewardedAd` to `hintsLeft`, increment `adRefillsUsed`, **persist immediately**, and after the ad closes show a short "+3 hints" animation on the button. Do NOT auto-use a hint; the player taps hint again.
- If the ad is dismissed before the reward, give nothing and show "Watch the full ad to earn hints."
- Never give free hints because an ad failed or the phone is offline.
- Preload one rewarded ad when the Game Screen opens (and again whenever the single loaded ad is consumed or expires). Handle ad expiry (re-load if the loaded ad is old, about an hour).
- **Connectivity regained:** when the network stream changes from offline to online and the hint is at 0 (or ads are needed soon), automatically preload; the icon changes from the offline style to the ready style without any user action.
- Retry policy for failed loads: exponential backoff (about 5 s, 15 s, 45 s), capped at 3 automatic attempts per offline/online episode; a user tap always triggers a fresh attempt. Never loop endlessly and never hammer the network.
- During the ad: mute/pause the background music and stop TTS; restore both afterwards (respecting the settings). Mark `adShowing = true` so the app lifecycle callbacks caused by the full-screen ad do NOT open the Pause modal or double-save; the game state stays frozen and input is locked until the ad closes. Dispose each ad object properly and load the next one afterwards.
- The daily challenge, normal levels and every game mode use the same controller.
- Add a small, tasteful hint-sheet or tooltip the first time the ad icon appears ("Out of hints? Watch a short ad to get 3 more") stored as a seen-flag.

## 1E. Android native configuration (edit carefully, you cannot build to verify)
- `AndroidManifest.xml`: `INTERNET`, `ACCESS_NETWORK_STATE`, the AD_ID permission (`com.google.android.gms.permission.AD_ID`), and the AdMob **App ID** `<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" ...>`. Missing App ID crashes the app at launch, so double check the tag and its placement inside `<application>`.
- Do not hardcode the live App ID: read it through a Gradle property (for example `ADMOB_APP_ID`) injected with `manifestPlaceholders`, defaulting to **Google's official sample Android App ID** (look it up in the official docs) so debug works. Document where the real value goes (`android/gradle.properties` or the user-level Gradle properties file, gitignored if it holds the real ID).
- Raise `minSdk` / `compileSdk` to what the pinned plugin requires and check that no other plugin conflicts; log the changes.
- Check that R8/ProGuard needs nothing extra for this plugin version (consult its docs) and that the TTS `queries` block from earlier is still intact.
- Do NOT run a build. Review the merged-manifest risks by reading the files and the docs instead, and list them under "First build verification".

## 1F. Consent (UMP) and privacy choices
- At startup (after the splash, non-blocking) request a consent info update and load/show the consent form **only if required**, using the current UMP Flutter APIs. Only call the SDK's ad requests when `canRequestAds` is true. If the device is offline when the app starts, skip silently and retry on the next launch and when the network returns before the first ad request.
- Settings gets a row **"Ad privacy choices"** shown only when the privacy options entry point is required, which re-opens the consent form.
- The consent flow must never block the game or the splash for more than a moment.

## 1G. Tests (using the fake ad service and a fake network service)
- State machine: every row of the table above, transitions offline -> online, load failure then retry, reward granted exactly once, early dismissal grants nothing, refill cap, persistence across restart, and no free hints on failure.
- `ad_config`: debug always resolves to test IDs even when live IDs are provided; release with empty IDs disables ads; no live ID is present anywhere in the repository (a test greps the source).
- Widget tests of the hint button in all states in light and dark, no overflow at 360x640, correct icons and messages, and the snackbar when offline.
- Lifecycle: while `adShowing`, a simulated `paused` lifecycle does not open the Pause modal.
- Daily mode and normal mode share the behaviour.

---

# TASK 2 — LEGAL PAGES AND GITHUB PAGES SITE (privacy policy for the Play listing and AdMob)

I will host the pages on **GitHub Pages**. Prepare everything so I only copy a folder, push it and paste URLs. You cannot know my identity, so use placeholders and never invent details.

## 2A. Single source of truth
- Create `legal/legal_config.json` with fields: `developerName`, `contactEmail`, `appName` ("TwistWord"), `packageName`, `websiteBaseUrl`, `privacyPolicyUrl`, `termsUrl`, `effectiveDate`, `country`. Fill unknown values with the placeholders `{{DEVELOPER_NAME}}`, `{{CONTACT_EMAIL}}`, etc.
- Write the policy texts once, in Markdown: `legal/privacy_policy.md` and `legal/terms_of_service.md`.
- Write `tool/build_legal.dart` (or Python) that generates BOTH: (a) the static website into `legal-site/` and (b) the in-app text assets (`assets/legal/privacy_policy.md`, `assets/legal/terms.md`) from those sources. Add a `--check` mode that **fails if any `{{PLACEHOLDER}}` remains** and prints which ones; it must pass before release but is allowed to fail now (log which placeholders I must fill).

## 2B. Privacy policy content (accurate to the real app; tell it like it is)
Cover at least: who the developer is and how to contact; the app is a single-player, mostly offline word game; **no account, no sign-in, no developer servers, no analytics, no selling of data**; gameplay progress, settings, found words and daily history are stored **only on the device** and removed by uninstalling or by "Reset Game Progress"; the **rewarded ads are provided by Google AdMob**, which may collect and use device identifiers such as the advertising ID, IP address and device/app information to serve and measure ads, with links to Google's own privacy and ad-settings pages; ads are optional and only shown when the player chooses to watch for hints; the consent form (Google UMP) where required (EEA/UK and similar) and how to change the choice from Settings; how to reset the advertising ID or opt out of personalized ads on Android; text-to-speech runs through the device's own engine (the app does not send words anywhere); **not directed to children under 13** and the app does not knowingly collect children's data; data retention and deletion; the player's rights in general terms (including the Indian DPDP Act, GDPR/UK GDPR and CCPA at a high level without legal overclaiming); the policy-change process and the effective date; contact email. Keep it clear and readable, not a wall of legalese. Terms of Service: simple, with license to use, no warranty, acceptable use, ads/rewards have no monetary value, changes, contact. Add a line in the repo README that I should have the texts reviewed because they are not legal advice.

## 2C. The static site in `legal-site/` (ready to push)
- Pure static HTML/CSS, **no JavaScript frameworks, no external requests, no trackers**, responsive, light/dark via `prefers-color-scheme`, using the app's palette and the Nunito font only if bundled locally (otherwise system font stack), no emojis.
- Structure:
  ```
  legal-site/
    index.html                     (simple landing page: app name, short description, links)
    twistword/
      privacy-policy/index.html
      terms/index.html
    app-ads.txt                    (with the AdMob line template, see below)
    .nojekyll
    404.html
    README.md                      (my step-by-step GitHub Pages instructions)
  ```
- `app-ads.txt` content: one line in the standard format `google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0`, with the publisher ID as an obvious placeholder (AdMob shows me the exact line; add a comment in README telling me to replace it with the exact line AdMob provides). Do not invent a publisher ID.
- `legal-site/README.md` must explain, for a beginner:
  1. **Option A (recommended):** create a repository named exactly `<my-username>.github.io`, copy the contents of `legal-site/` into the repository root, enable Pages (Settings > Pages > deploy from the main branch, root), and the resulting URLs: `https://<username>.github.io/`, `https://<username>.github.io/twistword/privacy-policy/` and `https://<username>.github.io/app-ads.txt`. Explain that `app-ads.txt` must sit at the **root of the website domain I list as the developer website** in Google Play, which is why this option is recommended.
  2. **Option B:** any other repository name makes a project site under a sub-path; the privacy and terms pages work, but `app-ads.txt` would not be at the domain root, so it will not verify.
  3. Where to paste the privacy URL: Play Console (App content > Privacy policy) and the AdMob app settings; the developer website field in Play Console and the app-ads.txt verification in AdMob (it can take up to about 24 hours; checking again later is normal). State honestly that `github.io` hosting usually works but that if AdMob cannot verify app-ads.txt, a cheap custom domain pointing to GitHub Pages is the fallback.
  4. How to re-run `tool/build_legal.dart` after editing the config or texts.
- Settings > About: **Privacy Policy** and **Terms of Service** open the in-app text (works offline) and also provide an "Open online version" action using `url_launcher` (add the package) pointing to the URLs from `legal_config.json`; if the URL is still a placeholder, hide that action.

## 2D. Tests
- The generator produces both outputs, identical text content, valid HTML (basic checks), and `--check` reports placeholders correctly; the in-app legal pages render in light and dark without overflow; no emoji in any legal file.

---

# TASK 3 — DAILY CHALLENGE WORDING + RULE-DEMO LETTERS

## 3A. The Daily Challenge is not a level
- Remove every level number or "Level 00/0" style label from anything related to the daily challenge: Game Screen header (show "Daily Challenge" and the date, for example "Fri, 4 Dec"), Pause modal, Rule Intro popup (use "Today's Twist" instead of "Level N"), Level Complete and Level Failed variants (use "Daily Challenge Complete" / "Almost There"), Home card, Daily screen, calendar, snackbars and logs shown to users.
- Model it as a separate game mode (`GameMode.daily` with a `dailyKey`), with **no level id** in UI, navigation titles or progress; it must never touch level progression, level stars or unlocks. Check routes, save files and analytics-free logs for any `levelId == 0`/`-1` hack and remove it.
- Tests: no daily screen/widget text matches a level-number pattern; daily completion never changes `highestUnlockedLevel` or level stars.

## 3B. Rule animations must use proper, meaningful letters
Problem: the rule demos show random or meaningless characters. Fix it properly:
- Each rule demo uses a **curated demo layout**: a small mini-grid that contains **only real words laid out as contiguous paths**. Every tile in the demo grid must belong to at least one demo word (the accepted word, the rejected word, or a clearly readable extra word). **No random filler letters, no gibberish.** Where a grid needs extra cells, either leave them empty/hidden or fill them with the letters of another real word placed as a contiguous path.
- The words spelled by the cursor must be clearly recognizable and **correctly spelled**; the rejected example must be a **real word that breaks that specific rule** (for example for `no_letter E`: allowed STAR, rejected TREE; for `min_length 4`: rejected CAT, allowed LAMP). The letters appear tile by tile in the word preview as the cursor moves, exactly matching the path.
- Build the layouts with a dev tool (`tool/build_rule_demos.dart`) that searches the strict dictionary (common words only, use the commonness flag) for each rule and each parameter value used in the 75 levels, creating a demo layout per rule + parameter, saved as `assets/rule_demos/demos.json`. Combined (multi-rule) demos are generated the same way: one word satisfying all rules, plus one word that breaks exactly one named rule.
- Update the `RuleDemo` widgets to read these layouts, so parameters (letters, numbers) always match the real level rule.
- Tests: every demo word exists in the dictionary and has a definition; the accepted word satisfies all rules (assert with the real rule objects); the rejected word breaks exactly the claimed rule; every path is contiguous under the demo's adjacency; **every tile belongs to a demo word** (no orphan/random letters); the layout exists for every rule + parameter used in `levels.json` and in the daily generator's possible rules; the widgets play a full loop in light and dark with no overflow.

---

# TASK 4 — AUDIT AND ADMOB SETUP GUIDE

## 4A. Audit for anything the ad integration could break
Check and fix (or list for me) every item, and record the results:
- Leftover assertions or docs claiming "no network", "no INTERNET permission" or "no ads" (README, tests, spec, onboarding text, settings text, credits).
- Offline behaviour of every screen with the new network service (airplane mode simulated in tests): splash does not wait on the ad SDK or consent; the game, daily, collection and TTS still work.
- Interaction between the ad and: music, TTS, pause/lifecycle autosave, in-progress save, undo/shuffle, daily mode, "No way forward" modal.
- No dead references to the old hint count; balance and hint tests updated for 3 hints.
- Dependency conflicts (`flutter pub get`, `flutter analyze` clean), plugin minimum versions vs the project's SDK/Gradle settings, duplicated or conflicting manifest entries, permissions list correctness.
- Anything in the code that could cause invalid traffic: accidental auto-clicks, ad shown without explicit user tap, ad shown on app start, too-frequent loads, any live ad ID usable in debug.
- Policy-sensitive UI: the ad icon is clearly labelled as "watch an ad", located where taps can't be accidental, and rewards are described honestly.
- Data-safety facts the app now has (advertising ID usage, network permissions) so the Play form can be answered correctly.

## 4B. Write `docs/ADMOB_SETUP.md` (my checklist, step by step, for a beginner)
Include, in this order:
1. **Audit findings:** what you found, what you fixed, and what only I can do.
2. **What to do inside AdMob** (exact clicks and what to copy where): create the AdMob account and accept the terms; add the app (Android) and note the **App ID** (contains `~`); create the **Rewarded** ad unit "Hint Refill" and note the **Ad Unit ID** (contains `/`); reward settings (reward amount does not matter for the app, the app grants its own hints); set up payments and tax info; create the **consent message** in Privacy & messaging (European regulations message, plus the option to show the privacy options entry); add the privacy policy URL and the `app-ads.txt` check; add my phone as a **test device**; how to avoid invalid-activity risks (never tap my own live ads).
3. **Where each value goes:** a table mapping each AdMob/Play value to the exact file or build flag (App ID -> Gradle property, Ad Unit ID -> `--dart-define=ADMOB_REWARDED_ANDROID=...`, test device -> `--dart-define=ADMOB_TEST_DEVICE_ID=...`, legal placeholders -> `legal/legal_config.json`), and the exact commands I will run later to run a debug build with test ads and to produce a release build with live IDs (write the commands, do not run them).
4. **Google Play Console tasks:** declare that the app contains ads; update the **Data safety** form with suggested answers based on the real app behaviour (advertising ID, device identifiers through AdMob, no data from developer servers, data not sold, encrypted in transit, deletion = uninstall/reset); privacy policy URL; target audience (not directed to children, 13+ or 18+ as I decide) and content rating; the developer website field and the app-ads.txt requirement.
5. **First build verification list** (things I must check on my phone because you could not build): app launches (no AdMob App ID crash), test rewarded ad loads and plays, reward adds 3 hints, closing early gives nothing, airplane mode shows the offline message, turning the network back on makes the ad ready without restarting, music/TTS resume after the ad, no Pause modal pops up after the ad, consent form behaves, the merged manifest has the permissions and App ID, the daily challenge has no level numbering, and the rule demos look correct.
6. **Go-live sequence:** test ads on device -> closed test with live ad unit -> wait for the new ad unit to start serving (can take a few hours) -> production.
7. **Common errors and fixes:** ad failed to load error codes (no fill, network, app ID mismatch, new ad unit not yet serving), app-ads.txt not verified, consent form not showing, "ads limited" notices.

## 4C. Finish
- Update README, `docs/GAME_LOGIC_SPEC.md` (hint economy, ad flow, daily naming, rule-demo data), `docs/TASKS.md`, and `docs/WORK_LOG.md`. Re-run `dart format .`, `flutter analyze` and `flutter test`. Remember: no build commands.
- Write the log entry `PROJECT COMPLETE (CR3)` and one final message to me (max 10 lines) listing: what I must fill in (legal placeholders, AdMob IDs), what to push to GitHub, and the first-build checks.
