import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/network/auth_refresh_interceptor.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/rides/data/pending_booking.dart';

final rideRepositoryProvider = Provider<RideRepository>(
  (ref) => RideRepository(
    ref.watch(dioProvider),
    pending: PendingBookingStore(ref.watch(secureStoreProvider)),
  ),
);

/// Ride statuses that mean the ride is over (an "active" ride in one of these is not a fresh booking).
const _doneStatuses = {
  'completed',
  'paid',
  'cancelled_by_rider',
  'cancelled_by_pilot',
  'cancelled_by_system',
  'no_pilot_found',
};

/// The payment method every ride is recorded with (the Wallet UPI choice is display-only for now).
/// Coupon checks use the same value so what is validated is what the server evaluates at booking.
const kBookingPaymentMethod = 'cash';

class RideRepository {
  RideRepository(this._dio, {PendingBookingStore? pending}) : _pending = pending;
  final Dio _dio;
  final PendingBookingStore? _pending;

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

  /// Books with a persisted idempotency key and survives weak networks.
  ///
  /// The key is stored BEFORE the request and reused by every retry (also after an app restart) until
  /// the server answers with a ride or a final error. If the request times out / drops, `GET /rides/active`
  /// is checked first: a ride the server already created opens as if the booking had answered normally.
  Future<Map<String, dynamic>> bookResilient({
    required String quoteId,
    String? payAt,
    String? couponCode,
    DateTime? now,
  }) async {
    final store = _pending;
    final p = store == null
        ? PendingBooking(
            quoteId: quoteId,
            idempotencyKey: PendingBooking.newKey(quoteId),
            createdAt: now ?? DateTime.now(),
          )
        : await store.keyFor(quoteId, now: now);
    try {
      final ride = await book(
        quoteId: quoteId,
        idempotencyKey: p.idempotencyKey,
        payAt: payAt,
        couponCode: couponCode,
      );
      await store?.clear();
      return ride;
    } on NetworkFailure {
      // Unknown outcome: the server may have created the ride while the answer was lost.
      final found = await _createdSince(p.createdAt);
      if (found != null) {
        await store?.clear();
        return found;
      }
      rethrow; // key stays stored: the rider's retry reuses it
    } on AppFailure catch (e) {
      // A coded server answer is final (nothing was booked). A bare 5xx is ambiguous: keep the key.
      if (e.code != null || e is! ServerFailure) await store?.clear();
      rethrow;
    }
  }

  /// The rider's live ride if it was created at/after [since] (a few seconds of clock slack), else null.
  /// Any failure of this check means "unknown", so the original error is shown.
  Future<Map<String, dynamic>?> _createdSince(DateTime since) async {
    try {
      final ride = await active();
      if (ride == null || ride['id'] is! String) return null;
      if (_doneStatuses.contains(ride['status'])) return null;
      final created = DateTime.tryParse('${ride['createdAt']}');
      if (created != null &&
          created.isBefore(since.subtract(const Duration(seconds: 10)))) {
        return null; // an older ride, not this booking
      }
      return ride;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> active() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/rides/active');
      return res.data?['ride'] as Map<String, dynamic>?;
    } catch (e) {
      // Still 401 with a freshly refreshed token: the session is over. (A 401 whose refresh could not
      // reach the server is not proof of that, and stays a plain failure.)
      if (e is DioException &&
          e.response?.statusCode == 401 &&
          e.requestOptions.extra[AuthRefreshInterceptor.retriedKey] == true) {
        throw const UnauthorizedFailure();
      }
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
