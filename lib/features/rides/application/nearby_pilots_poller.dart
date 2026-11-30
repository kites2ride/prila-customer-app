import 'dart:async';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';

typedef NearbyFetch =
    Future<List<VehicleFix>> Function(
      double lat,
      double lng,
      String serviceType,
    );

/// Fetches nearby pilots now and then every [interval] for one (origin, service) pair.
/// A response that arrives after the pair changed (or after [stop]) is dropped, so the map never
/// shows vehicles of a service the rider has already left. Cancel with [stop] in dispose().
class NearbyPilotsPoller {
  NearbyPilotsPoller({
    required this.fetch,
    required this.onResult,
    this.interval = const Duration(seconds: 6),
  });

  final NearbyFetch fetch;
  final void Function(List<VehicleFix> pilots) onResult;
  final Duration interval;

  Timer? _timer;
  var _gen = 0;
  String? _key;

  bool get running => _timer != null;

  /// Starts (or restarts) polling. A no-op when already polling the same origin + service.
  void start(LatLng origin, String serviceType) {
    final key =
        '$serviceType:${origin.latitude.toStringAsFixed(4)},${origin.longitude.toStringAsFixed(4)}';
    if (key == _key && running) return;
    _key = key;
    _timer?.cancel();
    final gen = ++_gen;
    Future<void> tick() async {
      try {
        final pilots = await fetch(
          origin.latitude,
          origin.longitude,
          serviceType,
        );
        if (gen == _gen) onResult(pilots);
      } catch (_) {
        // Keep what is on the map; the next tick tries again. Never invent vehicles.
      }
    }

    unawaited(tick());
    _timer = Timer.periodic(interval, (_) => tick());
  }

  void stop() {
    _gen++;
    _key = null;
    _timer?.cancel();
    _timer = null;
  }
}
