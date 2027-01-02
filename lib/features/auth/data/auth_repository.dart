import 'package:dio/dio.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/push/topic_subscription.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/storage/secure_store.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider), ref.watch(secureStoreProvider)),
);

class AuthRepository {
  AuthRepository(this._dio, this._store);

  final Dio _dio;
  final SecureStore _store;

  /// Digits in the login code: the server says so with every code it sends.
  int otpLength = 4;

  Future<String?> requestOtp(String phone) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/otp/request',
        data: {'phone': phone, 'app': 'customer'},
      );
      if (res.data?['codeLength'] case final int n when n >= 4 && n <= 6) otpLength = n;
      // Only surfaced in a DEMO_OTP=true build (see AppEnv.demoOtp); every other build ignores it
      // even if the server sends one.
      return AppEnv.showDebugOtp ? (res.data?['debugCode'] as String?) : null;
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Returns `isNewUser` (true -> show post-OTP profile setup).
  Future<bool> verifyOtp(String phone, String code) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/otp/verify',
        data: {'phone': phone, 'app': 'customer', 'code': code},
      );
      final data = res.data ?? {};
      await _store.write(SecureStore.accessTokenKey, data['accessToken'] as String);
      await _store.write(SecureStore.refreshTokenKey, data['refreshToken'] as String);
      await _store.write(SecureStore.phoneKey, phone);
      // A new login is incomplete until the server says otherwise.
      await _store.write(SecureStore.profileCompletedKey, data['profileCompleted'] == true ? '1' : '0');
      return data['isNewUser'] == true || data['profileCompleted'] != true;
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<bool> hasSession() async {
    final token = await _store.read(SecureStore.accessTokenKey);
    return token != null && token.isNotEmpty;
  }

  /// Removes this phone's push token first (needs the session), then clears it.
  Future<void> logout() async {
    // Revoke the refresh token server-side first (needs it, so before the wipe). Short timeout,
    // errors swallowed: sign-out always completes locally.
    try {
      final refresh = await _store.read(SecureStore.refreshTokenKey);
      if (refresh != null && refresh.isNotEmpty) {
        await _dio
            .post<Map<String, dynamic>>(
              '/auth/logout',
              data: {'refreshToken': refresh},
              options: Options(sendTimeout: const Duration(seconds: 4), receiveTimeout: const Duration(seconds: 4)),
            )
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      // offline / expired / server down: never blocks sign-out
    }
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _dio.delete<Map<String, dynamic>>('/notifications/token', data: {'token': token});
      }
    } catch (_) {
      // FCM not configured / offline: logging out must never fail because of push
    }
    // Stop city pushes for whoever signs in next on this phone (non-fatal, never blocks logout).
    await TopicSubscription(_store).clear();
    await _store.clearSession();
    await SeenCouponsStore.clear(); // the next rider on this phone starts with nothing seen
  }
}

/// The phone number the rider signed in with (null if not stored yet).
final riderPhoneProvider = FutureProvider<String?>((ref) => ref.watch(secureStoreProvider).read(SecureStore.phoneKey));

final authSessionProvider = FutureProvider<bool>((ref) {
  return ref.watch(authRepositoryProvider).hasSession();
});
