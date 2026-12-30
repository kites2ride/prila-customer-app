import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// What is wrong with location right now (none = all good).
enum LocationIssue { none, serviceOff, permissionDenied, permissionDeniedForever }

class LocationStatus {
  const LocationStatus({this.issue = LocationIssue.none, this.recoveries = 0});
  final LocationIssue issue;

  /// Counts off -> on transitions so screens can refresh the pickup fix exactly once per recovery.
  final int recoveries;

  bool get hasIssue => issue != LocationIssue.none;
}

/// Thin seam over the geolocator plugin so the controller is testable without platform channels.
abstract class LocationGateway {
  Future<bool> serviceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<void> openLocationSettings();
  Future<void> openAppSettings();
  Stream<bool> serviceStatus();
}

class GeolocatorGateway implements LocationGateway {
  const GeolocatorGateway();
  @override
  Future<bool> serviceEnabled() => Geolocator.isLocationServiceEnabled();
  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();
  @override
  Future<LocationPermission> requestPermission() => Geolocator.requestPermission();
  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();
  @override
  Stream<bool> serviceStatus() =>
      Geolocator.getServiceStatusStream().map((s) => s == ServiceStatus.enabled);
}

bool _defaultIsResumed() =>
    WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

/// Silent location watcher. It NEVER opens Settings or a dialog by itself: it only updates [state].
/// Settings / permission prompts run from [onBannerTap] (an explicit tap) and only while resumed.
/// The service-status listener lives only while the app is in the foreground.
class LocationStatusController extends StateNotifier<LocationStatus>
    with WidgetsBindingObserver {
  LocationStatusController({
    required LocationGateway gateway,
    bool Function()? isResumed,
    bool observeLifecycle = true,
    bool startInForeground = true,
  })  : _gw = gateway,
        _isResumed = isResumed ?? _defaultIsResumed,
        _observing = observeLifecycle,
        super(const LocationStatus()) {
    if (_observing) WidgetsBinding.instance.addObserver(this);
    if (startInForeground) onLifecycle(AppLifecycleState.resumed);
  }

  final LocationGateway _gw;
  final bool Function() _isResumed;
  final bool _observing;
  StreamSubscription<bool>? _sub;
  var _disposed = false;

  bool get listening => _sub != null;

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) => onLifecycle(s);

  void onLifecycle(AppLifecycleState s) {
    if (_disposed) return;
    if (s == AppLifecycleState.resumed) {
      _sub ??= _gw.serviceStatus().listen(
        handleServiceStatus,
        onError: (Object e) => _log('PrilaLocation: status stream: $e'),
      );
      refresh();
    } else {
      // paused / hidden / inactive / detached: stop listening immediately.
      _sub?.cancel();
      _sub = null;
    }
  }

  /// Plugin event. Only updates state; never launches anything.
  void handleServiceStatus(bool on) {
    if (_disposed) return;
    if (on) {
      refresh();
    } else {
      _set(LocationIssue.serviceOff);
    }
  }

  /// Silent re-check (no Settings, no prompt).
  Future<void> refresh() async {
    try {
      final on = await _gw.serviceEnabled();
      if (!on) return _set(LocationIssue.serviceOff);
      final p = await _gw.checkPermission();
      _set(switch (p) {
        LocationPermission.denied => LocationIssue.permissionDenied,
        LocationPermission.deniedForever => LocationIssue.permissionDeniedForever,
        _ => LocationIssue.none,
      });
    } catch (e) {
      _log('PrilaLocation: refresh failed: $e'); // unknown: never nag
    }
  }

  /// Explicit user tap on the banner. Refuses to run unless the app is resumed.
  Future<void> onBannerTap() async {
    if (_disposed || !_isResumed()) return;
    switch (state.issue) {
      case LocationIssue.none:
        return;
      case LocationIssue.serviceOff:
        await _gw.openLocationSettings(); // re-checked on resume
      case LocationIssue.permissionDenied:
        final p = await _gw.requestPermission();
        if (p == LocationPermission.deniedForever && !_disposed && _isResumed()) {
          await _gw.openAppSettings();
        }
        await refresh();
      case LocationIssue.permissionDeniedForever:
        await _gw.openAppSettings();
    }
  }

  void _set(LocationIssue next) {
    if (_disposed || next == state.issue) return;
    final recovered = state.hasIssue && next == LocationIssue.none;
    state = LocationStatus(
      issue: next,
      recoveries: state.recoveries + (recovered ? 1 : 0),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _sub = null;
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

final locationGatewayProvider = Provider<LocationGateway>((_) => const GeolocatorGateway());

final locationStatusProvider =
    StateNotifierProvider<LocationStatusController, LocationStatus>(
  (ref) => LocationStatusController(gateway: ref.watch(locationGatewayProvider)),
);

/// Location diagnostics only in debug builds (no location state in release logcat).
void _log(String message) {
  if (kDebugMode) debugPrint(message);
}
