import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/storage/secure_store.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(dioProvider), ref.watch(secureStoreProvider)),
);

class AuthRepository {
  AuthRepository(this._dio, this._store);

  final Dio _dio;
  final SecureStore _store;

  Future<String?> requestOtp(String phone) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/otp/request',
        data: {'phone': phone, 'app': 'customer'},
      );
      // Only ever surfaced in debug builds; release builds ignore it even if the server sends one.
      return kDebugMode ? (res.data?['debugCode'] as String?) : null;
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<void> verifyOtp(String phone, String code) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/otp/verify',
        data: {'phone': phone, 'app': 'customer', 'code': code},
      );
      final data = res.data ?? {};
      await _store.write(SecureStore.accessTokenKey, data['accessToken'] as String);
      await _store.write(SecureStore.refreshTokenKey, data['refreshToken'] as String);
      await _store.write(SecureStore.phoneKey, phone);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<bool> hasSession() async {
    final token = await _store.read(SecureStore.accessTokenKey);
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() => _store.clearSession();
}

/// The phone number the rider signed in with (null if not stored yet).
final riderPhoneProvider = FutureProvider<String?>((ref) => ref.watch(secureStoreProvider).read(SecureStore.phoneKey));

final authSessionProvider = FutureProvider<bool>((ref) {
  return ref.watch(authRepositoryProvider).hasSession();
});
