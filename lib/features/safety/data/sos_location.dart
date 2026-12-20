import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// One GPS reading used for an SOS alert or a live ping.
class SosFix {
  const SosFix({required this.lat, required this.lng, this.accuracyMeters});
  final double lat;
  final double lng;
  final double? accuracyMeters;
}

/// Why no reading is available, so the sheet can say what to fix while the 112 call stays one tap away.
enum SosLocationIssue { none, serviceOff, denied, deniedForever, unavailable }

class SosLocationResult {
  const SosLocationResult.ok(SosFix this.fix) : issue = SosLocationIssue.none;
  const SosLocationResult.failed(this.issue) : fix = null;
  final SosFix? fix;
  final SosLocationIssue issue;
}

/// Never blocks an emergency: a fresh fix for at most 3 s, then the last known position straight away.
abstract class SosLocator {
  Future<SosLocationResult> capture();
}

class GeolocatorSosLocator implements SosLocator {
  const GeolocatorSosLocator();

  static const _timeLimit = Duration(seconds: 3);

  @override
  Future<SosLocationResult> capture() async {
    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && serviceOn) {
        perm = await Geolocator.requestPermission();
      }
      final allowed =
          perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse;
      if (allowed && serviceOn) {
        try {
          final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: _timeLimit,
            ),
          );
          return SosLocationResult.ok(_fix(p));
        } catch (_) {
          // Timed out or failed: fall through to the last known position.
        }
      }
      if (allowed) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return SosLocationResult.ok(_fix(last));
      }
      if (!serviceOn) {
        return const SosLocationResult.failed(SosLocationIssue.serviceOff);
      }
      if (perm == LocationPermission.deniedForever) {
        return const SosLocationResult.failed(SosLocationIssue.deniedForever);
      }
      if (!allowed) {
        return const SosLocationResult.failed(SosLocationIssue.denied);
      }
      return const SosLocationResult.failed(SosLocationIssue.unavailable);
    } catch (_) {
      return const SosLocationResult.failed(SosLocationIssue.unavailable);
    }
  }

  static SosFix _fix(Position p) => SosFix(
    lat: p.latitude,
    lng: p.longitude,
    accuracyMeters: p.accuracy > 0 ? p.accuracy : null,
  );
}

final sosLocatorProvider = Provider<SosLocator>(
  (_) => const GeolocatorSosLocator(),
);
