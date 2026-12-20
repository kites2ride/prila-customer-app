import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/api_client.dart';

final ridePinRepositoryProvider = Provider<RidePinRepository>(
  (ref) => RidePinRepository(ref.watch(dioProvider)),
);

/// The rider's own fixed Ride PIN (shown in Settings). `autoDispose`: never kept around once the screen closes.
final ridePinProvider = FutureProvider.autoDispose<String>(
  (ref) => ref.watch(ridePinRepositoryProvider).fetch(),
);

/// `GET /rider/ride-pin` and `POST /rider/ride-pin/regenerate` (the api client unwraps `{ ok, data }`).
class RidePinRepository {
  RidePinRepository(this._dio);
  final Dio _dio;

  Future<String> fetch() async {
    try {
      final res = await _dio.get<dynamic>('/rider/ride-pin');
      return _pin(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Rotates the PIN. A ride that has not started is re-keyed server-side too (and unlocked if it was locked).
  Future<String> regenerate() async {
    try {
      final res = await _dio.post<dynamic>('/rider/ride-pin/regenerate');
      return _pin(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  static String _pin(dynamic d) {
    final raw = d is Map ? (d['data'] is Map ? (d['data'] as Map)['ridePin'] : d['ridePin']) : null;
    final pin = raw?.toString() ?? '';
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) throw const UnknownFailure();
    return pin;
  }
}
