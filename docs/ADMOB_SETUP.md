# AdMob, UMP Consent & Play Console Setup Guide (TwistWord)

This is your step-by-step checklist to take TwistWord from test ads to live Google AdMob rewarded ads and Google Play release.

---

## 1. Audit Findings (CR3)

### Found & Fixed in Codebase
- **Hint economy & persistence:** Replaced `hintsPerLevel = 5` with `freeHintsPerLevel = 3`, `hintsPerRewardedAd = 3`, and `maxAdRefillsPerLevel = 3` (`GameConfig`), persisted `hintsLeft` and `adRefillsUsed` in `GameSnapshot` / `ActiveGameSave` / `ActiveDailySave` (schema v5 with v1–v4 migration), and added `PlayerStats.adsWatched` and `PlayerProgress.adHintTooltipSeen`.
- **Ad & consent isolation:** Added `lib/core/ads/` (`ad_config.dart`, `rewarded_ad_service.dart`, `consent_service.dart`, `network_status_service.dart`, `hint_ad_controller.dart`). Debug/profile builds **always** resolve to Google's official test rewarded ad unit ID (`ca-app-pub-3940256099942544/5224354917`); release builds read `String.fromEnvironment('ADMOB_REWARDED_ANDROID')` and gracefully disable refills if empty.
- **Lifecycle & audio/TTS safety:** While `adShowing` is true, `GameScreen` and `TwistWordApp` suppress `PauseModal` and duplicate autosaves; background music and TTS are paused before the ad and restored afterward.
- **Android manifest & Gradle:** Added `INTERNET`, `ACCESS_NETWORK_STATE`, `com.google.android.gms.permission.AD_ID`, and `<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAppId}" />` inside `<application>` (keeping TTS `<queries>` intact). Raised `minSdk = 24` and `compileSdk = 36` to match `google_mobile_ads: ^9.2.0`.
- **Invalid traffic & policy safeguards:** Only opt-in rewarded ads are used (no banners, interstitials, or app-open ads); ads are never shown on app start or without an explicit tap on `Ad +3`; automatic load retries use 5s / 15s / 45s backoff capped at 3 attempts per online episode; offline taps show an honest snackbar and never grant free hints.
- **Daily Challenge naming & Rule Demos:** Removed all `Level 00` / `Level 0` labels from Daily Challenge (`GameMode.daily`), and replaced filler letters in `RuleDemo` with curated `assets/rule_demos/demos.json` layouts (common words only, zero orphan tiles).

### What Only You Can Do
1. Fill in your identity, URLs, and AdMob publisher ID in `legal/legal_config.json`, run `dart run tool/build_legal.dart` + `--check`, and publish `legal-site/` to GitHub Pages.
2. Create your AdMob App, Rewarded Ad Unit, and UMP Consent Message, then supply your real `ADMOB_APP_ID` and `ADMOB_REWARDED_ANDROID` at build time.
3. Run your first Android build on a real device and complete the **First Build Verification** checklist below (builds were intentionally not run during CR3).

---

## 2. What to Do Inside Google AdMob

1. **Create an AdMob account:** Sign in at https://admob.google.com and accept the terms.
2. **Add your app (Android):**
   - Go to **Apps > Add app**.
   - Platform: **Android**.
   - Is the app listed on a supported app store? Choose **No** (until you publish; you can link it later).
   - App name: `TwistWord`.
   - Copy your **App ID** (looks like `ca-app-pub-1234567890123456~1234567890` — note the `~`).
3. **Create the Rewarded Ad Unit:**
   - Inside your TwistWord app in AdMob, go to **Ad units > Add ad unit > Rewarded**.
   - Ad unit name: `Hint Refill`.
   - Reward settings: leave defaults (e.g. `1` `Reward`); TwistWord ignores the AdMob reward payload and grants its own `3` hints when `onUserEarnedReward` fires.
   - Copy your **Ad Unit ID** (looks like `ca-app-pub-1234567890123456/1234567890` — note the `/`).
4. **Payments & tax info:** Complete **Payments > Payment info** so AdMob activates live serving.
5. **Create the UMP Consent Message:**
   - Go to **Privacy & messaging > European regulations (GDPR) > Create message**.
   - Link your `TwistWord` app and paste your live Privacy Policy URL (`https://<your-username>.github.io/twistword/privacy-policy/`).
   - Enable the option to allow users to **revoke/manage consent** (this triggers TwistWord's **Settings > Ad privacy choices** row in required regions).
   - Publish the message. (Optionally also publish a US State regulations message if desired.)
6. **App settings & `app-ads.txt`:**
   - Go to **Apps > View all apps > app-ads.txt > How to set up app-ads.txt** and copy the exact line (`google.com, pub-..., DIRECT, f08c47fec0942fa0`).
   - Put your `pub-...` ID into `legal/legal_config.json` (`admobPublisherId`) and re-run `dart run tool/build_legal.dart`.
7. **Add your phone as a Test Device:**
   - In AdMob: **Settings > Test devices > Add test device** (Android, enter your phone's Advertising ID from Android **Settings > Google > Ads**), OR check `logcat` during a debug run for `Use RequestConfiguration.Builder().setTestDeviceIds(Arrays.asList("..."))` and pass `--dart-define=ADMOB_TEST_DEVICE_ID=...`.
8. **Avoid Invalid Traffic:** **Never tap your own live ads.** Always test with debug builds (which force Google's test ad unit) or with your device registered as a test device.

---

## 3. Where Each Value Goes

| Value | Format / Example | Where It Goes |
|---|---|---|
| AdMob Android **App ID** | `ca-app-pub-XXXX~YYYY` | `~/.gradle/gradle.properties` (recommended, outside git): `ADMOB_APP_ID=ca-app-pub-XXXX~YYYY` (or pass `-PADMOB_APP_ID=...`). Defaults to Google's sample App ID `ca-app-pub-3940256099942544~3347511713` if unset. |
| AdMob **Rewarded Ad Unit ID** | `ca-app-pub-XXXX/ZZZZ` | Release build flag: `--dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/ZZZZ` |
| Optional **Test Device ID** | `33BE2250B43518CCDA7DE426D04EE231` | Run/build flag: `--dart-define=ADMOB_TEST_DEVICE_ID=...` (comma-separated for multiple) |
| Developer / Legal Info | Name, email, URLs, `pub-...` | `legal/legal_config.json`, then run `dart run tool/build_legal.dart` and `dart run tool/build_legal.dart --check` |

### Commands to Run Later

Debug run on connected Android phone (uses Google test ads automatically):
```bash
flutter run --dart-define=ADMOB_TEST_DEVICE_ID=YOUR_DEVICE_HASHED_ID
```

Release APK / App Bundle with live AdMob IDs (release builds fail with a clear error if either `ADMOB_APP_ID` or `ADMOB_REWARDED_ANDROID` is missing; debug/profile builds keep using Google's test IDs):
```bash
flutter build appbundle --release \
  --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/ZZZZ \
  -PADMOB_APP_ID=ca-app-pub-XXXX~YYYY
```
For an APK instead of an App Bundle:
```bash
flutter build apk --release \
  --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-XXXX/ZZZZ \
  -PADMOB_APP_ID=ca-app-pub-XXXX~YYYY
```
*(Or put `ADMOB_APP_ID=ca-app-pub-XXXX~YYYY` in your user-level `C:\Users\<you>\.gradle\gradle.properties` so you don't have to pass `-P` each time.)*

---

## 4. Google Play Console Tasks

1. **Ads declaration (**App content > Ads**):** Select **Yes, my app contains ads**.
2. **Privacy Policy URL (**App content > Privacy policy**):** Paste `https://<your-username>.github.io/twistword/privacy-policy/`.
3. **Developer Website (**Store presence > Store settings**):** Paste `https://<your-username>.github.io/` (must match the domain hosting `/app-ads.txt`).
4. **Target Audience & Content Rating:**
   - Target age group: **13+ / 18+** (do **not** select under-13, matching our Privacy Policy and `AgeRestrictedTreatment.unspecified`).
   - Complete the IARC Content Rating questionnaire.
5. **Data Safety Form (**App content > Data safety**):**
   - Does your app collect or share any of the required user data types? **Yes** (due to Google AdMob SDK).
   - Is all user data collected encrypted in transit? **Yes** (AdMob uses HTTPS/TLS).
   - Do you provide a way for users to request that their data is deleted? **Yes** (or explain local deletion via Settings > Reset Game Progress / uninstall; developer operates no servers).
   - Data types collected (via Google Mobile Ads SDK, optional when user watches rewarded ads):
     - **Device or other IDs** (Android Advertising ID) — Collected, Shared with third parties (Google AdMob), Purpose: Advertising or marketing, Optional (only when user taps to watch rewarded hints).
     - **App activity / App interactions** (ad impressions/clicks) — Collected, Shared with Google AdMob, Purpose: Advertising or marketing / Fraud prevention.
     - **Approximate location** (inferred from IP by AdMob) — Collected, Shared with Google AdMob, Purpose: Advertising or marketing.
   - **No** developer servers, **no** account data, **no** analytics, **no** data sold.

---

## 5. First Build Verification Checklist

Because no build commands were run during CR3, verify these on your Android device on the first build:
1. App launches cleanly without crashing from a missing `com.google.android.gms.ads.APPLICATION_ID` meta-data tag.
2. Debug build loads and plays Google's test rewarded ad when tapping `Ad +3`.
3. Watching the full test ad adds `+3` hints, shows the `+3 hints` badge animation, increments `adRefillsUsed`, and persists across app kill/relaunch.
4. Closing the ad early grants `0` hints and shows `"Watch the full ad to earn hints."`.
5. Turning on Airplane Mode shows the wifi-off overlay on `Ad +3` and tapping it shows `"No internet connection. Connect to watch a short ad for more hints."`.
6. Turning internet back on automatically preloads the ad and switches the icon back to ready without restarting the app.
7. Background music and TTS stop/pause during the ad and resume properly afterward (respecting Settings).
8. No `PauseModal` pops up when the full-screen ad opens or closes.
9. UMP consent form appears when tested in EEA debug geography (or required region), and **Settings > Ad privacy choices** appears when required and re-opens the form.
10. Inspect `build/app/intermediates/merged_manifests/.../AndroidManifest.xml` to confirm `INTERNET`, `ACCESS_NETWORK_STATE`, `AD_ID`, `APPLICATION_ID`, and `<queries>` (`TTS_SERVICE`, `PROCESS_TEXT`) are all present without conflicts.
11. Daily Challenge header, Pause modal, Rule Intro (`TODAY'S TWIST`), Complete, and Failed screens show zero `Level 00` / `Level 0` labels.
12. Rule Intro animations show only real common words with zero random/orphan tiles.

---

## 6. Go-Live Sequence

1. Verify test ads end-to-end on a physical device using a debug build.
2. Upload a release `.aab` (built with your live `ADMOB_APP_ID` and `ADMOB_REWARDED_ANDROID`) to a **Google Play Closed Testing** track.
3. Wait a few hours for the newly created AdMob ad unit to begin serving live impressions (and verify `app-ads.txt` in AdMob within ~24 hours).
4. Promote to **Production** once closed-test verification passes.

---

## 7. Common Errors & Fixes

- **No fill / Error code 3 (`ERROR_CODE_NO_FILL`):** Normal for brand-new ad units or regions with low inventory; wait a few hours after creating the ad unit, or test with Google's test IDs in debug.
- **Network error (`ERROR_CODE_NETWORK_ERROR`):** Device is offline or DNS/ad-blocker is blocking `googleads.g.doubleclick.net`.
- **App ID mismatch / crash on startup:** Ensure `ADMOB_APP_ID` uses `~` (App ID) and `ADMOB_REWARDED_ANDROID` uses `/` (Ad Unit ID) — never swap them.
- **`app-ads.txt` not verified:** Confirm it is at `https://<your-domain>/app-ads.txt` (domain root, Option A in `legal-site/README.md`) and wait up to 24 hours. If `github.io` fails verification, point a custom domain to GitHub Pages.
- **Consent form not showing:** Confirm your GDPR message is **Published** in AdMob **Privacy & messaging** and linked to the app. Outside the EEA/UK, UMP correctly reports consent as not required.
- **"Ad serving has been limited":** Usually caused by invalid traffic (tapping your own live ads) or unlinked Play Store listing during testing; always use test ads/test devices during development.
