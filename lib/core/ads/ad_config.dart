import 'package:flutter/foundation.dart';

/// Master switch for rewarded ads.
const bool kAdsEnabled = true;

/// Environment-aware AdMob configuration.
///
/// In debug and profile builds, this ALWAYS resolves to Google's official
/// Android test rewarded ad unit ID, ignoring any configured live IDs.
/// In release builds, it reads `--dart-define=ADMOB_REWARDED_ANDROID=...`;
/// if empty, rewarded ads are disabled gracefully.
class AdConfig {
  const AdConfig({
    this.adsEnabled = kAdsEnabled,
    this.isReleaseMode = kReleaseMode,
    this.liveRewardedAndroidId = _envRewardedAndroid,
    this.rawTestDeviceIds = _envTestDeviceId,
  });

  /// Official Google Mobile Ads Android test rewarded ad unit ID.
  static const String testRewardedAndroidId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String _envRewardedAndroid = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
  );
  static const String _envTestDeviceId = String.fromEnvironment(
    'ADMOB_TEST_DEVICE_ID',
  );

  final bool adsEnabled;
  final bool isReleaseMode;
  final String liveRewardedAndroidId;
  final String rawTestDeviceIds;

  /// Resolved rewarded ad unit ID, or `null` when ads are disabled or
  /// unconfigured in release mode.
  String? get rewardedAdUnitId {
    if (!adsEnabled) return null;
    if (!isReleaseMode) {
      return testRewardedAndroidId;
    }
    final trimmed = liveRewardedAndroidId.trim();
    if (trimmed.isEmpty) {
      debugPrint(
        'AdConfig warning: ADMOB_REWARDED_ANDROID is empty in release mode; '
        'rewarded hint refills are disabled.',
      );
      return null;
    }
    return trimmed;
  }

  bool get isRewardedEnabled => rewardedAdUnitId != null;

  /// Optional test device IDs supplied via `--dart-define=ADMOB_TEST_DEVICE_ID=...`.
  List<String> get testDeviceIds => rawTestDeviceIds
      .split(',')
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toList(growable: false);
}
