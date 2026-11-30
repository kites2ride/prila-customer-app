import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';

final devicesRepositoryProvider = Provider<DevicesRepository>(
  (ref) => DevicesRepository(ref.watch(dioProvider)),
);

class DevicesRepository {
  DevicesRepository(this._dio);
  final Dio _dio;

  Future<void> registerPushToken({required String pushToken, required String platform}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/devices/push-token',
        data: {'pushToken': pushToken, 'platform': platform},
      );
    } catch (_) {
      /* optional until FCM ready */
    }
  }

  /// Token + app version + real OS permission state (`POST /notifications/token`).
  Future<void> registerNotificationToken({
    required String token,
    required String platform,
    String? appVersion,
    bool enabled = true,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/notifications/token',
        data: {
          'token': token,
          'platform': platform,
          'appVersion': ?appVersion,
          'notificationsEnabled': enabled,
        },
      );
    } catch (_) {
      // Older server: fall back to the original endpoint.
      await registerPushToken(pushToken: token, platform: platform);
    }
  }

  /// Called on logout so the next account on this phone never gets this rider's pushes.
  Future<void> unregisterNotificationToken(String token) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/notifications/token', data: {'token': token});
    } catch (_) {
      /* best effort */
    }
  }

  /// One page of the inbox plus the unread count. [category]: ride | offer | …
  Future<({List<Map<String, dynamic>> items, int unread})> inbox({String? category, int page = 1}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {'page': page, 'limit': 50, 'category': ?category},
      );
      final raw = res.data?['items'];
      final items = raw is List
          ? raw.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
          : <Map<String, dynamic>>[];
      return (items: items, unread: (res.data?['unreadCount'] as num?)?.toInt() ?? 0);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<void> markAllRead() async {
    try {
      await _dio.patch<Map<String, dynamic>>('/notifications/read-all', data: <String, dynamic>{});
    } catch (_) {}
  }

  Future<void> setPromoOptIn(bool value) async {
    try {
      await _dio.patch<Map<String, dynamic>>('/notifications/preferences', data: {'promoOptIn': value});
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<void> syncPermissions({
    String? locationPermission,
    String? notificationPermission,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/devices/permissions',
        data: {
          'locationPermission': ?locationPermission,
          'notificationPermission': ?notificationPermission,
        },
      );
    } catch (_) {
      /* ignore */
    }
  }

  Future<List<Map<String, dynamic>>> notifications() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {'page': 1, 'limit': 40},
      );
      final items = res.data?['items'];
      if (items is List) {
        return items.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> markRead(String id) async {
    try {
      await _dio.patch<Map<String, dynamic>>('/notifications/$id/read', data: <String, dynamic>{});
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> createShare(String rideId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/rides/$rideId/share');
      return res.data;
    } catch (_) {
      return null;
    }
  }

  /// Optionally carries the rider's saved emergency contact so the server can notify them.
  Future<void> triggerSos({String? rideId, double? lat, double? lng, String? emergencyContactName, String? emergencyContactPhone}) async {
    await _dio.post<Map<String, dynamic>>(
      '/sos',
      data: {
        'rideId': ?rideId,
        'lat': ?lat,
        'lng': ?lng,
        if (emergencyContactPhone != null)
          'emergencyContact': {'name': ?emergencyContactName, 'phone': emergencyContactPhone},
      },
    );
  }
}
