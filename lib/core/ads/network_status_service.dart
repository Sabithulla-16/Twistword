import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reports whether a network interface is available.
///
/// Note: interface availability does not guarantee internet reachability;
/// callers should also treat actual ad load failures as truth.
abstract interface class NetworkStatusService {
  bool get isOnline;
  Stream<bool> get onStatusChanged;
  Future<bool> checkOnline();
  void dispose();
}

class ConnectivityNetworkStatusService implements NetworkStatusService {
  ConnectivityNetworkStatusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    try {
      _sub = _connectivity.onConnectivityChanged.listen((results) {
        _update(_hasNetwork(results));
      });
    } catch (_) {
      // Safe when ServicesBinding is not initialized (e.g. pure Dart unit tests).
    }
  }

  final Connectivity _connectivity;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _isOnline = true;

  @override
  bool get isOnline => _isOnline;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  Future<bool> checkOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _update(_hasNetwork(results));
    } catch (_) {
      // Keep current state if platform plugin is unavailable (e.g. unit tests).
    }
    return _isOnline;
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  void _update(bool online) {
    if (_isOnline == online) return;
    _isOnline = online;
    if (!_controller.isClosed) {
      _controller.add(online);
    }
  }

  @override
  void dispose() {
    try {
      unawaited(_sub?.cancel());
    } catch (_) {
      // Safe when ServicesBinding is not initialized.
    }
    unawaited(_controller.close());
  }
}

/// Controllable in-memory [NetworkStatusService] for tests.
class FakeNetworkStatusService implements NetworkStatusService {
  FakeNetworkStatusService({bool initialOnline = true})
    : _isOnline = initialOnline;

  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _isOnline;

  @override
  bool get isOnline => _isOnline;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  @override
  Future<bool> checkOnline() async => _isOnline;

  void setOnline(bool online) {
    if (_isOnline == online) return;
    _isOnline = online;
    if (!_controller.isClosed) {
      _controller.add(online);
    }
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

final networkStatusServiceProvider = Provider<NetworkStatusService>((ref) {
  final service = ConnectivityNetworkStatusService();
  ref.onDispose(service.dispose);
  return service;
});
