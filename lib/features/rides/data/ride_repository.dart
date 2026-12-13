import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';

final rideRepositoryProvider = Provider<RideRepository>(
  (ref) => RideRepository(ref.watch(dioProvider)),
);

/// The payment method every ride is recorded with (the Wallet UPI choice is display-only for now).
/// Coupon checks use the same value so what is validated is what the server evaluates at booking.
const kBookingPaymentMethod = 'cash';

class RideRepository {
  RideRepository(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> estimate({
    required String serviceType,
    required double pickupLat,
    required double pickupLng,
    required String pickupName,
    required double dropLat,
    required double dropLng,
    required String dropName,
    String pickupAddress = '',
    String dropAddress = '',
    bool shakthi = false,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/rides/estimate',
        data: {
          'serviceType': serviceType,
          'pickup': {
            'lat': pickupLat,
            'lng': pickupLng,
            'name': pickupName,
            if (pickupAddress.isNotEmpty) 'address': _clip(pickupAddress),
          },
          'drop': {
            'lat': dropLat,
            'lng': dropLng,
            'name': dropName,
            if (dropAddress.isNotEmpty) 'address': _clip(dropAddress),
          },
          'shakthiRequested': shakthi,
          'paymentMethod': kBookingPaymentMethod,
        },
      );
      return res.data ?? {};
    } catch (e) {
      throw mapDioError(e);
    }
  }

  static String _clip(String s) => s.length > 200 ? s.substring(0, 200) : s;

  Future<Map<String, dynamic>> book({
    required String quoteId,
    required String idempotencyKey,
    String? payAt,
    String? couponCode,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/rides',
        data: {
          'quoteId': quoteId,
          'idempotencyKey': idempotencyKey,
          'paymentMethod': kBookingPaymentMethod,
          'payAt': ?payAt, // parcels only: 'pickup' | 'drop'
          // An admin coupon the server validated for this trip; it re-checks and reserves it at booking.
          'couponCode': ?couponCode,
        },
      );
      return res.data ?? {};
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<Map<String, dynamic>?> active() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/rides/active');
      return res.data?['ride'] as Map<String, dynamic>?;
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<Map<String, dynamic>> get(String id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/rides/$id');
      return res.data ?? {};
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Rider cancel. [rematch] = "Find another Captain": the same ride goes back to searching.
  Future<Map<String, dynamic>> cancel(
    String id,
    String reasonCode, {
    String? reasonText,
    bool rematch = false,
  }) async {
    try {
      final text = reasonText?.trim();
      final res = await _dio.post<Map<String, dynamic>>(
        '/rides/$id/cancel',
        data: {
          'reasonCode': reasonCode,
          if (text != null && text.isNotEmpty) 'reasonText': text,
          if (rematch) 'rematch': true,
        },
      );
      return res.data ?? {};
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Raise the fare while no pilot accepts. [boostPaise] is the TOTAL extra wanted (not an increment),
  /// so a retry or double tap can never charge twice. The server re-opens the search and returns the ride.
  Future<Map<String, dynamic>> boost(String id, int boostPaise) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/rides/$id/boost',
        data: {'boostPaise': boostPaise},
      );
      return res.data ?? {};
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<Map<String, dynamic>> rate(
    String id,
    int rating,
    List<String> tags,
  ) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/rides/$id/rate',
        data: {'rating': rating, 'tags': tags},
      );
      return res.data ?? {};
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<List<Map<String, dynamic>>> history() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/rides',
        queryParameters: {'page': 1, 'limit': 20},
      );
      final items = res.data?['items'] as List? ?? [];
      return items
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    } catch (e) {
      throw mapDioError(e);
    }
  }
}
