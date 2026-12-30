import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// `true` while the device looks offline: connectivity reports no network, or the shared Dio client
/// just failed to reach the server (cleared by the next response or the next connectivity change).
///
/// Defaults to online when the platform plugin is missing (widget tests, unsupported platforms),
/// so nothing shows unless we actually know the network is gone. Override in tests:
/// `offlineProvider.overrideWith(() => FixedOffline(true))`.
final offlineProvider = NotifierProvider<OfflineNotifier, bool>(OfflineNotifier.new);

class OfflineNotifier extends Notifier<bool> {
  bool _noNetwork = false;
  bool _unreachable = false;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  @override
  bool build() {
    ref.onDispose(() => _sub?.cancel());
    _listen();
    return false;
  }

  void _listen() {
    try {
      final connectivity = Connectivity();
      _sub = connectivity.onConnectivityChanged.listen(
        _onResults,
        onError: (Object _) {}, // MissingPluginException in tests: stay "online"
      );
      connectivity.checkConnectivity().then(_onResults, onError: (Object _) {});
    } catch (e) {
      if (kDebugMode) debugPrint('connectivity unavailable: $e');
    }
  }

  void _onResults(List<ConnectivityResult> results) {
    _noNetwork = results.isEmpty || results.every((r) => r == ConnectivityResult.none);
    // A network change is a fresh start: let the next request decide reachability again.
    _unreachable = false;
    _emit();
  }

  /// The Dio client could not reach the server (connection error).
  void markUnreachable() {
    _unreachable = true;
    _emit();
  }

  /// The Dio client got any response from the server.
  void markReachable() {
    if (!_unreachable) return;
    _unreachable = false;
    _emit();
  }

  void _emit() {
    final next = _noNetwork || _unreachable;
    if (next != state) state = next;
  }
}

/// Test helper: a fixed online/offline value with no platform channels.
class FixedOffline extends OfflineNotifier {
  FixedOffline(this.value);
  final bool value;

  @override
  bool build() => value;

  @override
  void markUnreachable() {}

  @override
  void markReachable() {}
}
