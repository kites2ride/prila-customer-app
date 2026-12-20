import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/safety/data/sos_location.dart';

/// The server's SosAlert, reduced to what the app needs.
class SosAlertRef {
  const SosAlertRef({required this.id, this.mapsUrl, this.status = 'OPEN'});
  final String id;
  final String? mapsUrl;

  /// Normalised to upper case: the server may send `OPEN` or the legacy `open`.
  final String status;
  bool get isOpen => status == 'OPEN';

  /// Accepts the bare alert or a still-wrapped `{ ok, data }` envelope.
  factory SosAlertRef.fromJson(Map<String, dynamic> raw) {
    final j = raw['data'] is Map ? (raw['data'] as Map).cast<String, dynamic>() : raw;
    return SosAlertRef(
      id: (j['id'] ?? j['_id']).toString(),
      mapsUrl: j['mapsUrl'] as String?,
      status: ((j['status'] as String?) ?? 'OPEN').trim().toUpperCase(),
    );
  }
}

final sosRepositoryProvider = Provider<SosRepository>(
  (ref) => SosRepository(ref.watch(dioProvider)),
);

/// `POST /sos/trigger` (201 new alert, 200 an open alert reused; both are success) then `PATCH /sos/:id/location` pings (the api client unwraps the `{ ok, data }` envelope).
class SosRepository {
  SosRepository(this._dio);
  final Dio _dio;

  /// [emergencyContactPhone] / [emergencyContactName] are the rider's saved contact; the key is omitted when
  /// none is saved (the server then falls back to the profile it has on file).
  Future<SosAlertRef> trigger({
    String? rideId,
    required SosFix fix,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/sos/trigger',
      data: {
        'rideId': ?rideId,
        'lat': fix.lat,
        'lng': fix.lng,
        'accuracyMeters': ?fix.accuracyMeters,
        if (emergencyContactPhone != null && emergencyContactPhone.isNotEmpty)
          'emergencyContact': {
            if (emergencyContactName != null && emergencyContactName.isNotEmpty)
              'name': emergencyContactName,
            'phone': emergencyContactPhone,
          },
      },
      // 200 and 201 are both success; only non-2xx throws.
      options: Options(validateStatus: (c) => c != null && c >= 200 && c < 300),
    );
    return SosAlertRef.fromJson(res.data ?? const {});
  }

  Future<void> updateLocation(String id, SosFix fix) async {
    await _dio.patch<Map<String, dynamic>>(
      '/sos/$id/location',
      data: {
        'lat': fix.lat,
        'lng': fix.lng,
        'accuracyMeters': ?fix.accuracyMeters,
      },
    );
  }
}
