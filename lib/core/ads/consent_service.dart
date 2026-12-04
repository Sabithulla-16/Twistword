import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Snapshot of UMP consent status.
class ConsentSnapshot {
  const ConsentSnapshot({
    this.canRequestAds = false,
    this.isPrivacyOptionsRequired = false,
    this.hasAttemptedUpdate = false,
  });

  final bool canRequestAds;
  final bool isPrivacyOptionsRequired;
  final bool hasAttemptedUpdate;
}

/// Wrapper around Google's User Messaging Platform (UMP) consent APIs.
abstract interface class ConsentService {
  ConsentSnapshot get current;
  Stream<ConsentSnapshot> get onChanged;
  Future<ConsentSnapshot> requestConsentIfNeeded();
  Future<void> showPrivacyOptionsForm();
  void dispose();
}

class UmpConsentService implements ConsentService {
  final StreamController<ConsentSnapshot> _controller =
      StreamController<ConsentSnapshot>.broadcast();
  ConsentSnapshot _current = const ConsentSnapshot();
  bool _inFlight = false;

  @override
  ConsentSnapshot get current => _current;

  @override
  Stream<ConsentSnapshot> get onChanged => _controller.stream;

  @override
  Future<ConsentSnapshot> requestConsentIfNeeded() async {
    if (_inFlight) return _current;
    _inFlight = true;
    final completer = Completer<ConsentSnapshot>();
    try {
      final params = ConsentRequestParameters();
      runZonedGuarded(
        () {
          ConsentInformation.instance.requestConsentInfoUpdate(
            params,
            () async {
              try {
                await _loadAndShowFormIfRequired();
                await _refreshStatus(attempted: true);
              } catch (e) {
                debugPrint('UMP form flow error: $e');
                await _refreshStatus(attempted: true);
              }
              if (!completer.isCompleted) completer.complete(_current);
            },
            (FormError error) async {
              debugPrint(
                'UMP consent info update skipped/failed '
                '(${error.errorCode}): ${error.message}',
              );
              await _refreshStatus(attempted: false);
              if (!completer.isCompleted) completer.complete(_current);
            },
          );
        },
        (error, _) {
          debugPrint('UMP platform channel unavailable: $error');
          if (!completer.isCompleted) completer.complete(_current);
        },
      );
      return await completer.future;
    } catch (e) {
      debugPrint('UMP unavailable: $e');
      return _current;
    } finally {
      _inFlight = false;
    }
  }

  Future<void> _loadAndShowFormIfRequired() {
    final completer = Completer<void>();
    ConsentForm.loadAndShowConsentFormIfRequired((FormError? formError) {
      if (formError != null) {
        debugPrint(
          'UMP consent form error (${formError.errorCode}): '
          '${formError.message}',
        );
      }
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  Future<void> _refreshStatus({required bool attempted}) async {
    try {
      final canRequest = await ConsentInformation.instance.canRequestAds();
      final privacyStatus = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      _emit(
        ConsentSnapshot(
          canRequestAds: canRequest,
          isPrivacyOptionsRequired:
              privacyStatus == PrivacyOptionsRequirementStatus.required,
          hasAttemptedUpdate: attempted || _current.hasAttemptedUpdate,
        ),
      );
    } catch (e) {
      debugPrint('UMP status refresh error: $e');
    }
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    final completer = Completer<void>();
    try {
      ConsentForm.showPrivacyOptionsForm((FormError? formError) async {
        if (formError != null) {
          debugPrint(
            'UMP privacy options error (${formError.errorCode}): '
            '${formError.message}',
          );
        }
        await _refreshStatus(attempted: true);
        if (!completer.isCompleted) completer.complete();
      });
      await completer.future;
    } catch (e) {
      debugPrint('Failed to open UMP privacy options form: $e');
    }
  }

  void _emit(ConsentSnapshot next) {
    _current = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Controllable in-memory [ConsentService] for tests.
class FakeConsentService implements ConsentService {
  FakeConsentService({
    bool canRequestAds = true,
    bool isPrivacyOptionsRequired = false,
  }) : _current = ConsentSnapshot(
         canRequestAds: canRequestAds,
         isPrivacyOptionsRequired: isPrivacyOptionsRequired,
         hasAttemptedUpdate: true,
       );

  final StreamController<ConsentSnapshot> _controller =
      StreamController<ConsentSnapshot>.broadcast();
  ConsentSnapshot _current;
  int requestCalls = 0;
  int privacyFormCalls = 0;

  @override
  ConsentSnapshot get current => _current;

  @override
  Stream<ConsentSnapshot> get onChanged => _controller.stream;

  void setStatus({bool? canRequestAds, bool? isPrivacyOptionsRequired}) {
    _current = ConsentSnapshot(
      canRequestAds: canRequestAds ?? _current.canRequestAds,
      isPrivacyOptionsRequired:
          isPrivacyOptionsRequired ?? _current.isPrivacyOptionsRequired,
      hasAttemptedUpdate: _current.hasAttemptedUpdate,
    );
    if (!_controller.isClosed) {
      _controller.add(_current);
    }
  }

  @override
  Future<ConsentSnapshot> requestConsentIfNeeded() async {
    requestCalls++;
    return _current;
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    privacyFormCalls++;
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

final consentServiceProvider = Provider<ConsentService>((ref) {
  final service = UmpConsentService();
  ref.onDispose(service.dispose);
  return service;
});

final consentSnapshotProvider = StreamProvider<ConsentSnapshot>((ref) async* {
  final service = ref.watch(consentServiceProvider);
  yield service.current;
  yield* service.onChanged;
});
