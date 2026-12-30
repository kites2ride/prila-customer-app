import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Result of [LocationAccuracyService.ensure].
enum AccuracyOutcome {
  /// Permission granted and the phone's location is on (the rider tapped "Turn on" or it already was).
  enabled,

  /// The rider tapped "No, thanks" (or the system dialog could not be shown).
  declined,

  /// Runtime permission refused this time; asking again is allowed.
  permissionDenied,

  /// "Don't ask again": only the app settings screen can fix it.
  permissionDeniedForever,
}

/// The rider tapped "No, thanks" on the system dialog this session. While true Home does not re-open the
/// dialog by itself (no popup loop); it resets when location is switched back on or the rider taps the chip.
final locationDeclinedProvider = StateProvider<bool>((_) => false);

final locationAccuracyServiceProvider = Provider<LocationAccuracyService>(
  (_) => const LocationAccuracyService(),
);

/// Permission first, then Google's one-tap "Turn on Location Accuracy" dialog (Android, via
/// `SettingsClient` in MainActivity). Fetching the position / address stays with `LocationService`.
class LocationAccuracyService {
  const LocationAccuracyService();

  static const _channel = MethodChannel('com.prila/location_settings');

  Future<AccuracyOutcome> ensure({bool askPermission = true}) async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && askPermission) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        return AccuracyOutcome.permissionDeniedForever;
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.unableToDetermine) {
        return AccuracyOutcome.permissionDenied;
      }
      return await _servicesOn()
          ? AccuracyOutcome.enabled
          : AccuracyOutcome.declined;
    } catch (e) {
      _log('PrilaLocation: ensure failed: $e');
      return AccuracyOutcome.declined;
    }
  }

  Future<bool> serviceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return true; // unknown: never nag on a plugin error
    }
  }

  /// Live on/off of the phone's location switch (true = on).
  Stream<bool> serviceStatus() => Geolocator.getServiceStatusStream()
      .map((s) => s == ServiceStatus.enabled)
      .handleError((Object e) => _log('PrilaLocation: status stream error: $e'));

  Future<void> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> _servicesOn() async {
    if (!kIsWeb && Platform.isAndroid) {
      try {
        final ok = await _channel.invokeMethod<bool>('requestLocationAccuracy');
        return ok ?? false;
      } on PlatformException catch (e) {
        _log('PrilaLocation: requestLocationAccuracy failed: $e');
        return serviceEnabled();
      } on MissingPluginException catch (e) {
        _log('PrilaLocation: location_settings channel missing: $e');
        return serviceEnabled();
      }
    }
    // iOS has no in-app switch: send the rider to Settings; the app re-checks when it resumes.
    if (await serviceEnabled()) return true;
    await Geolocator.openLocationSettings();
    return false;
  }
}

/// Location diagnostics only in debug builds (no location state in release logcat).
void _log(String message) {
  if (kDebugMode) debugPrint(message);
}
