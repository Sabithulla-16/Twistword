import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/gameplay/models/game_config.dart';
import '../audio/audio_service.dart';
import '../audio/tts_service.dart';
import '../storage/storage_providers.dart';
import 'consent_service.dart';
import 'network_status_service.dart';
import 'rewarded_ad_service.dart';

/// Visual state for the Hint / Rewarded-Ad button.
enum HintButtonVisualState {
  hasHints,
  adReady,
  adLoading,
  offline,
  loadFailedRetry,
  refillCapReached,
  adsDisabled,
}

class HintAdState extends Equatable {
  const HintAdState({
    this.visualState = HintButtonVisualState.hasHints,
    this.hintsLeft = GameConfig.freeHintsPerLevel,
    this.adRefillsUsed = 0,
    this.adShowing = false,
    this.justGrantedHints = false,
    this.showFirstTimeTooltip = false,
    this.feedbackMessage,
    this.feedbackIsSnackbar = false,
  });

  final HintButtonVisualState visualState;
  final int hintsLeft;
  final int adRefillsUsed;
  final bool adShowing;
  final bool justGrantedHints;
  final bool showFirstTimeTooltip;
  final String? feedbackMessage;
  final bool feedbackIsSnackbar;

  int get adRefillsRemaining =>
      (GameConfig.maxAdRefillsPerLevel - adRefillsUsed).clamp(
        0,
        GameConfig.maxAdRefillsPerLevel,
      );

  HintAdState copyWith({
    HintButtonVisualState? visualState,
    int? hintsLeft,
    int? adRefillsUsed,
    bool? adShowing,
    bool? justGrantedHints,
    bool? showFirstTimeTooltip,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? feedbackIsSnackbar,
  }) {
    return HintAdState(
      visualState: visualState ?? this.visualState,
      hintsLeft: hintsLeft ?? this.hintsLeft,
      adRefillsUsed: adRefillsUsed ?? this.adRefillsUsed,
      adShowing: adShowing ?? this.adShowing,
      justGrantedHints: justGrantedHints ?? this.justGrantedHints,
      showFirstTimeTooltip: showFirstTimeTooltip ?? this.showFirstTimeTooltip,
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      feedbackIsSnackbar: feedbackIsSnackbar ?? this.feedbackIsSnackbar,
    );
  }

  @override
  List<Object?> get props => [
    visualState,
    hintsLeft,
    adRefillsUsed,
    adShowing,
    justGrantedHints,
    showFirstTimeTooltip,
    feedbackMessage,
    feedbackIsSnackbar,
  ];
}

/// Manages UMP consent, non-blocking Mobile Ads SDK initialization, preloading,
/// exponential backoff retries, connectivity-regained preloading, and the
/// rewarded-ad hint button state machine.
class HintAdController extends Notifier<HintAdState> {
  static const List<Duration> _retryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
  ];
  static const Duration _tapLoadTimeout = Duration(seconds: 8);

  StreamSubscription<bool>? _networkSub;
  Timer? _retryTimer;
  Timer? _grantedAnimTimer;
  int _autoRetryAttempts = 0;
  bool _sdkInitStarted = false;
  bool _lastLoadFailed = false;

  @override
  HintAdState build() {
    final network = ref.watch(networkStatusServiceProvider);
    _networkSub?.cancel();
    _networkSub = network.onStatusChanged.listen(_onConnectivityChanged);
    ref.onDispose(() {
      _networkSub?.cancel();
      _retryTimer?.cancel();
      _grantedAnimTimer?.cancel();
    });
    return const HintAdState();
  }

  /// Non-blocking startup initialization (called after Splash finishes).
  Future<void> initializeAfterSplash() async {
    if (_sdkInitStarted) return;
    _sdkInitStarted = true;
    final adService = ref.read(rewardedAdServiceProvider);
    if (adService.isAdsDisabled) {
      _recomputeVisualState();
      return;
    }
    final network = ref.read(networkStatusServiceProvider);
    final online = await network.checkOnline();
    if (!online) {
      // Offline at launch: skip UMP silently and retry when network returns.
      _sdkInitStarted = false;
      _recomputeVisualState();
      return;
    }

    final consent = ref.read(consentServiceProvider);
    final snapshot = await consent.requestConsentIfNeeded();
    if (snapshot.canRequestAds) {
      await adService.initialize();
    }
    _recomputeVisualState();
  }

  /// Called whenever the Game Screen opens or engine hint/refill counts change.
  void syncFromGame({required int hintsLeft, required int adRefillsUsed}) {
    final progress = ref.read(progressRepositoryProvider).loadProgress();
    final showTooltip =
        hintsLeft <= 0 &&
        adRefillsUsed < GameConfig.maxAdRefillsPerLevel &&
        !ref.read(rewardedAdServiceProvider).isAdsDisabled &&
        !progress.adHintTooltipSeen;

    state = state.copyWith(
      hintsLeft: hintsLeft,
      adRefillsUsed: adRefillsUsed,
      showFirstTimeTooltip: showTooltip,
    );
    _recomputeVisualState();

    // Preload when entering Game Screen (or when hints are low/zero).
    if (!ref.read(rewardedAdServiceProvider).isAdsDisabled &&
        ref.read(networkStatusServiceProvider).isOnline) {
      unawaited(ensurePreloaded());
    }
  }

  void dismissFirstTimeTooltip() {
    if (!state.showFirstTimeTooltip) return;
    state = state.copyWith(showFirstTimeTooltip: false);
    unawaited(ref.read(progressRepositoryProvider).markAdHintTooltipSeen());
  }

  void clearFeedback() {
    if (state.feedbackMessage == null) return;
    state = state.copyWith(clearFeedback: true, feedbackIsSnackbar: false);
  }

  Future<void> ensurePreloaded() async {
    final adService = ref.read(rewardedAdServiceProvider);
    final network = ref.read(networkStatusServiceProvider);
    final consent = ref.read(consentServiceProvider);

    if (adService.isAdsDisabled || !network.isOnline) {
      _recomputeVisualState();
      return;
    }
    if (!consent.current.hasAttemptedUpdate) {
      final snap = await consent.requestConsentIfNeeded();
      if (!snap.canRequestAds) {
        _recomputeVisualState();
        return;
      }
    } else if (!consent.current.canRequestAds) {
      _recomputeVisualState();
      return;
    }

    if (adService.isReady || adService.isLoading) {
      _recomputeVisualState();
      return;
    }

    _lastLoadFailed = false;
    state = state.copyWith(
      visualState: _computeVisualState(forceLoading: true),
    );
    final ok = await adService.preload();
    _lastLoadFailed = !ok;
    if (ok) {
      _autoRetryAttempts = 0;
      _retryTimer?.cancel();
    } else {
      _scheduleRetryIfAllowed();
    }
    _recomputeVisualState();
  }

  /// Handles tapping the hint button in all states of the CR3 §1D table.
  Future<void> handleHintTap({
    required VoidCallback onUseNormalHint,
    required Future<bool> Function() onGrantAdRefill,
  }) async {
    dismissFirstTimeTooltip();

    if (state.adShowing) return;

    if (state.hintsLeft > 0) {
      onUseNormalHint();
      return;
    }

    await handleAdRefillTap(onGrantAdRefill: onGrantAdRefill);
  }

  /// Triggers the rewarded-ad refill flow directly (used for both Hints and
  /// Shuffles).
  Future<void> handleAdRefillTap({
    required Future<bool> Function() onGrantAdRefill,
  }) async {
    if (state.adShowing) return;

    final adService = ref.read(rewardedAdServiceProvider);
    final network = ref.read(networkStatusServiceProvider);

    if (adService.isAdsDisabled) {
      state = state.copyWith(
        visualState: HintButtonVisualState.adsDisabled,
        feedbackMessage: 'Hint refills are unavailable right now.',
        feedbackIsSnackbar: true,
      );
      return;
    }

    if (state.adRefillsRemaining <= 0) {
      state = state.copyWith(
        visualState: HintButtonVisualState.refillCapReached,
        feedbackMessage: "You've used all hint refills for this level.",
        feedbackIsSnackbar: true,
      );
      return;
    }

    final online = await network.checkOnline();
    if (!online) {
      state = state.copyWith(
        visualState: HintButtonVisualState.offline,
        feedbackMessage:
            'No internet connection. Connect to watch a short ad for more hints.',
        feedbackIsSnackbar: true,
      );
      return;
    }

    if (adService.isReady) {
      await _presentRewardedAd(onGrantAdRefill: onGrantAdRefill);
      return;
    }

    // Either currently loading or previous load failed: show spinner & wait up to 8s.
    state = state.copyWith(
      visualState: HintButtonVisualState.adLoading,
      feedbackMessage: 'Loading ad...',
      feedbackIsSnackbar: false,
    );

    final loaded = await _loadWithTimeout();
    if (!loaded || !adService.isReady) {
      _lastLoadFailed = true;
      _recomputeVisualState();
      state = state.copyWith(
        feedbackMessage: "Ad isn't ready yet. Please try again in a moment.",
        feedbackIsSnackbar: true,
      );
      return;
    }

    _lastLoadFailed = false;
    await _presentRewardedAd(onGrantAdRefill: onGrantAdRefill);
  }

  Future<bool> _loadWithTimeout() async {
    final consent = ref.read(consentServiceProvider);
    if (!consent.current.hasAttemptedUpdate) {
      final snap = await consent.requestConsentIfNeeded();
      if (!snap.canRequestAds) return false;
    } else if (!consent.current.canRequestAds) {
      return false;
    }

    final adService = ref.read(rewardedAdServiceProvider);
    try {
      return await adService.preload().timeout(
        _tapLoadTimeout,
        onTimeout: () => false,
      );
    } catch (e) {
      debugPrint('RewardedAd preload timeout/error: $e');
      return false;
    }
  }

  Future<void> _presentRewardedAd({
    required Future<bool> Function() onGrantAdRefill,
  }) async {
    final adService = ref.read(rewardedAdServiceProvider);
    final audio = ref.read(audioServiceProvider);
    final tts = ref.read(ttsServiceProvider);

    state = state.copyWith(adShowing: true, clearFeedback: true);
    await tts.stop();
    await audio.pauseMusic();

    RewardedAdOutcome outcome;
    try {
      outcome = await adService.show();
    } catch (e) {
      debugPrint('RewardedAd.show error: $e');
      outcome = RewardedAdOutcome.failedToShow;
    }

    state = state.copyWith(adShowing: false);
    await audio.resumeMusic();

    switch (outcome) {
      case RewardedAdOutcome.rewarded:
        final granted = await onGrantAdRefill();
        if (granted) {
          await ref.read(progressRepositoryProvider).recordAdWatched();
          _grantedAnimTimer?.cancel();
          state = state.copyWith(
            justGrantedHints: true,
            feedbackMessage: '+${GameConfig.hintsPerRewardedAd} hints',
            feedbackIsSnackbar: false,
          );
          _grantedAnimTimer = Timer(const Duration(milliseconds: 1800), () {
            state = state.copyWith(justGrantedHints: false);
          });
        }
      case RewardedAdOutcome.dismissedEarly:
        state = state.copyWith(
          feedbackMessage: 'Watch the full ad to earn hints.',
          feedbackIsSnackbar: true,
        );
      case RewardedAdOutcome.notReady:
      case RewardedAdOutcome.failedToShow:
        _lastLoadFailed = true;
        state = state.copyWith(
          feedbackMessage: "Ad isn't ready yet. Please try again in a moment.",
          feedbackIsSnackbar: true,
        );
      case RewardedAdOutcome.adsDisabled:
        state = state.copyWith(
          feedbackMessage: 'Hint refills are unavailable right now.',
          feedbackIsSnackbar: true,
        );
    }

    _recomputeVisualState();
  }

  void _onConnectivityChanged(bool online) {
    if (!online) {
      _retryTimer?.cancel();
      _autoRetryAttempts = 0;
      _recomputeVisualState();
      return;
    }

    // Connectivity regained: reset retry budget and preload if hints are 0
    // (or consent hasn't been checked yet).
    _autoRetryAttempts = 0;
    _lastLoadFailed = false;
    _recomputeVisualState();
    if (state.hintsLeft <= 0 && state.adRefillsRemaining > 0) {
      unawaited(ensurePreloaded());
    }
  }

  void _scheduleRetryIfAllowed() {
    if (_autoRetryAttempts >= _retryDelays.length) return;
    if (!ref.read(networkStatusServiceProvider).isOnline) return;
    final delay = _retryDelays[_autoRetryAttempts];
    _autoRetryAttempts++;
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (ref.read(networkStatusServiceProvider).isOnline &&
          !ref.read(rewardedAdServiceProvider).isReady) {
        unawaited(ensurePreloaded());
      }
    });
  }

  void _recomputeVisualState() {
    state = state.copyWith(visualState: _computeVisualState());
  }

  HintButtonVisualState _computeVisualState({bool forceLoading = false}) {
    if (state.hintsLeft > 0) {
      return HintButtonVisualState.hasHints;
    }
    final adService = ref.read(rewardedAdServiceProvider);
    if (adService.isAdsDisabled) {
      return HintButtonVisualState.adsDisabled;
    }
    if (state.adRefillsRemaining <= 0) {
      return HintButtonVisualState.refillCapReached;
    }
    if (!ref.read(networkStatusServiceProvider).isOnline) {
      return HintButtonVisualState.offline;
    }
    if (forceLoading || adService.isLoading) {
      return HintButtonVisualState.adLoading;
    }
    if (adService.isReady) {
      return HintButtonVisualState.adReady;
    }
    if (_lastLoadFailed) {
      return HintButtonVisualState.loadFailedRetry;
    }
    return HintButtonVisualState.adReady;
  }
}

final hintAdControllerProvider =
    NotifierProvider<HintAdController, HintAdState>(HintAdController.new);
