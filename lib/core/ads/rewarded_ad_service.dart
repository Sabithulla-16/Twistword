import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Result of attempting to present a rewarded ad.
enum RewardedAdOutcome {
  rewarded,
  dismissedEarly,
  notReady,
  failedToShow,
  adsDisabled,
}

/// Abstract rewarded-ad gateway so controllers/widgets never depend directly
/// on `google_mobile_ads`.
abstract interface class RewardedAdService {
  bool get isInitialized;
  bool get isReady;
  bool get isLoading;
  bool get isAdsDisabled;

  Future<void> initialize();
  Future<bool> preload();
  Future<RewardedAdOutcome> show();
  void dispose();
}

/// Production Google Mobile Ads implementation (rewarded format only).
class GoogleRewardedAdService implements RewardedAdService {
  GoogleRewardedAdService({AdConfig? config})
    : _config = config ?? const AdConfig();

  static const Duration _adExpiry = Duration(minutes: 55);

  final AdConfig _config;
  RewardedAd? _rewardedAd;
  DateTime? _loadedAt;
  bool _isInitialized = false;
  bool _isLoading = false;
  bool _isAdsDisabled = false;
  Completer<bool>? _loadCompleter;

  @override
  bool get isInitialized => _isInitialized;

  @override
  bool get isLoading => _isLoading;

  @override
  bool get isAdsDisabled => _isAdsDisabled || !_config.isRewardedEnabled;

  @override
  bool get isReady {
    final ad = _rewardedAd;
    final loadedAt = _loadedAt;
    if (ad == null || loadedAt == null) return false;
    if (DateTime.now().difference(loadedAt) >= _adExpiry) {
      return false;
    }
    return true;
  }

  @override
  Future<void> initialize() async {
    if (_isInitialized || isAdsDisabled) {
      if (!_config.isRewardedEnabled) _isAdsDisabled = true;
      return;
    }
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
          maxAdContentRating: MaxAdContentRating.g,
          testDeviceIds: _config.testDeviceIds,
        ),
      );
      await MobileAds.instance.initialize();
      _isInitialized = true;
    } catch (e) {
      debugPrint('MobileAds.initialize failed: $e');
      _isAdsDisabled = true;
    }
  }

  @override
  Future<bool> preload() async {
    if (isAdsDisabled) return false;
    if (!_isInitialized) {
      await initialize();
      if (isAdsDisabled) return false;
    }

    // Discard expired ad if needed.
    if (_rewardedAd != null && !isReady) {
      _rewardedAd?.dispose();
      _rewardedAd = null;
      _loadedAt = null;
    }

    if (isReady) return true;
    if (_isLoading && _loadCompleter != null) {
      return _loadCompleter!.future;
    }

    final adUnitId = _config.rewardedAdUnitId;
    if (adUnitId == null) {
      _isAdsDisabled = true;
      return false;
    }

    _isLoading = true;
    final completer = Completer<bool>();
    _loadCompleter = completer;

    try {
      RewardedAd.load(
        adUnitId: adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            _rewardedAd?.dispose();
            _rewardedAd = ad;
            _loadedAt = DateTime.now();
            _isLoading = false;
            if (!completer.isCompleted) completer.complete(true);
          },
          onAdFailedToLoad: (LoadAdError error) {
            debugPrint('RewardedAd failed to load: $error');
            _rewardedAd = null;
            _loadedAt = null;
            _isLoading = false;
            if (!completer.isCompleted) completer.complete(false);
          },
        ),
      );
    } catch (e) {
      debugPrint('RewardedAd.load threw: $e');
      _isLoading = false;
      if (!completer.isCompleted) completer.complete(false);
    }

    return completer.future;
  }

  @override
  Future<RewardedAdOutcome> show() async {
    if (isAdsDisabled) return RewardedAdOutcome.adsDisabled;
    if (!isReady) {
      _rewardedAd?.dispose();
      _rewardedAd = null;
      _loadedAt = null;
      return RewardedAdOutcome.notReady;
    }

    final ad = _rewardedAd!;
    _rewardedAd = null;
    _loadedAt = null;

    final completer = Completer<RewardedAdOutcome>();
    var earnedReward = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdFailedToShowFullScreenContent: (RewardedAd failedAd, AdError error) {
        debugPrint('RewardedAd failed to show: $error');
        failedAd.dispose();
        if (!completer.isCompleted) {
          completer.complete(RewardedAdOutcome.failedToShow);
        }
        unawaited(preload());
      },
      onAdDismissedFullScreenContent: (RewardedAd dismissedAd) {
        dismissedAd.dispose();
        if (!completer.isCompleted) {
          completer.complete(
            earnedReward
                ? RewardedAdOutcome.rewarded
                : RewardedAdOutcome.dismissedEarly,
          );
        }
        unawaited(preload());
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (AdWithoutView _, RewardItem _) {
          earnedReward = true;
        },
      );
    } catch (e) {
      debugPrint('RewardedAd.show threw: $e');
      ad.dispose();
      if (!completer.isCompleted) {
        completer.complete(RewardedAdOutcome.failedToShow);
      }
      unawaited(preload());
    }

    return completer.future;
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
    _loadedAt = null;
  }
}

/// Controllable in-memory [RewardedAdService] for unit & widget tests.
class FakeRewardedAdService implements RewardedAdService {
  FakeRewardedAdService({
    this.adsDisabled = false,
    this.nextLoadSucceeds = true,
    this.nextShowOutcome = RewardedAdOutcome.rewarded,
    this.loadDelay = Duration.zero,
    this.showDelay = Duration.zero,
  });

  bool adsDisabled;
  bool nextLoadSucceeds;
  RewardedAdOutcome nextShowOutcome;
  Duration loadDelay;
  Duration showDelay;

  bool _isInitialized = false;
  bool _isReady = false;
  bool _isLoading = false;
  int preloadCount = 0;
  int showCount = 0;

  @override
  bool get isInitialized => _isInitialized;

  @override
  bool get isReady => _isReady && !adsDisabled;

  @override
  bool get isLoading => _isLoading;

  @override
  bool get isAdsDisabled => adsDisabled;

  void forceReady(bool ready) {
    _isReady = ready;
    _isLoading = false;
  }

  @override
  Future<void> initialize() async {
    if (!adsDisabled) {
      _isInitialized = true;
    }
  }

  @override
  Future<bool> preload() async {
    if (adsDisabled) return false;
    if (_isReady) return true;
    preloadCount++;
    _isLoading = true;
    if (loadDelay > Duration.zero) {
      await Future<void>.delayed(loadDelay);
    }
    _isLoading = false;
    _isReady = nextLoadSucceeds;
    return _isReady;
  }

  @override
  Future<RewardedAdOutcome> show() async {
    if (adsDisabled) return RewardedAdOutcome.adsDisabled;
    if (!_isReady) return RewardedAdOutcome.notReady;
    showCount++;
    _isReady = false;
    if (showDelay > Duration.zero) {
      await Future<void>.delayed(showDelay);
    }
    return nextShowOutcome;
  }

  @override
  void dispose() {
    _isReady = false;
    _isLoading = false;
  }
}

final adConfigProvider = Provider<AdConfig>((ref) => const AdConfig());

final rewardedAdServiceProvider = Provider<RewardedAdService>((ref) {
  final config = ref.watch(adConfigProvider);
  final service = GoogleRewardedAdService(config: config);
  ref.onDispose(service.dispose);
  return service;
});
