import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';
import 'package:customer/core/maps/vehicle_marker_factory.dart';
import 'package:customer/core/network/api_client.dart';

final nearbyPilotsRepositoryProvider = Provider<NearbyPilotsRepository>(
  (ref) => NearbyPilotsRepository(ref.watch(dioProvider)),
);

/// Last `shaktiPilotsNearbyCount` the server reported for the rider's pickup (null = unknown).
final shaktiNearbyCountProvider = StateProvider<int?>((ref) => null);

/// Per-ride Shakti choice carried into the confirm screen ("Try Shakti Again" -> true, "any Captain" -> false).
final shaktiRequestProvider = StateProvider<bool>((ref) => false);

/// Idle pilots around a point, for the pre-booking map. Anonymous: an opaque id + position only.
class NearbyPilotsRepository {
  NearbyPilotsRepository(this._dio);
  final Dio _dio;

  Future<List<VehicleFix>> nearby({
    required double lat,
    required double lng,
    required String serviceType,
    double radiusKm = 5,
  }) async => (await nearbyWithShakti(lat: lat, lng: lng, serviceType: serviceType, radiusKm: radiusKm)).$1;

  /// Pilots plus the server's count of Shakti-eligible Captains around the pickup.
  Future<(List<VehicleFix>, int?)> nearbyWithShakti({
    required double lat,
    required double lng,
    required String serviceType,
    double radiusKm = 5,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/pilots/nearby',
        queryParameters: {
          'lat': lat,
          'lng': lng,
          'serviceType': serviceType,
          'radiusKm': radiusKm,
        },
      );
      final count = res.data?['shaktiPilotsNearbyCount'];
      return (parseNearby(res.data), count is num ? count.toInt() : null);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Tolerant parser: rows without an id or a usable position are skipped, never fake-filled.
  static List<VehicleFix> parseNearby(Map<String, dynamic>? data) {
    final raw = data?['pilots'];
    if (raw is! List) return const [];
    final out = <VehicleFix>[];
    for (final p in raw) {
      if (p is! Map) continue;
      final id = p['id'];
      final lat = p['lat'];
      final lng = p['lng'];
      if (id == null || lat is! num || lng is! num) continue;
      out.add(
        VehicleFix(
          id: '$id',
          position: LatLng(lat.toDouble(), lng.toDouble()),
          vehicleType: normalizeVehicleType(p['vehicleType']),
          heading: (p['heading'] as num?)?.toDouble(),
        ),
      );
    }
    return out;
  }
}
