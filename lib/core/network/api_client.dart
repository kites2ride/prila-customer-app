import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/auth_refresh_interceptor.dart';
import 'package:customer/core/network/connectivity_status.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/core/storage/secure_store.dart';

final dioProvider = Provider<Dio>((ref) {
  final store = ref.watch(secureStoreProvider);
  final pickerCache = ref.read(pickerCacheProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: AppEnv.apiBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  // Feeds the app-wide "No internet" strip: a connection error shows it, any response clears it.
  void reachability(bool reached) {
    try {
      final status = ref.read(offlineProvider.notifier);
      reached ? status.markReachable() : status.markUnreachable();
    } catch (_) {}
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onResponse: (response, handler) {
        reachability(true);
        handler.next(response);
      },
      onError: (error, handler) {
        if (error.response != null) {
          reachability(true);
        } else if (error.type == DioExceptionType.connectionError) {
          reachability(false);
        }
        handler.next(error);
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await store.read(SecureStore.accessTokenKey);
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        final data = response.data;
        if (data is Map && data['ok'] == false) {
          final err = data['error'] as Map? ?? {};
          handler.reject(
            DioException(
              requestOptions: response.requestOptions,
              response: response,
              type: DioExceptionType.badResponse,
              error: ServerFailure(
                (err['message'] as String?) ?? 'Request failed',
                code: err['code'] as String?,
              ),
            ),
          );
          return;
        }
        if (data is Map && data.containsKey('data')) {
          response.data = data['data'];
        }
        handler.next(response);
      },
    ),
  );

  dio.interceptors.add(
    AuthRefreshInterceptor(
      dio: dio,
      readRefreshToken: () => store.read(SecureStore.refreshTokenKey),
      readAccessToken: () => store.read(SecureStore.accessTokenKey),
      saveTokens: (access, refresh) async {
        await store.write(SecureStore.accessTokenKey, access);
        if (refresh != null) await store.write(SecureStore.refreshTokenKey, refresh);
      },
      // Forced sign-out: ID photos still in the cache go too, as on a normal logout.
      clearSession: () async {
        await store.clearSession();
        unawaited(pickerCache.sweep());
      },
      callRefresh: (refreshToken) async {
        // A separate client with no interceptors, so a failing refresh can never recurse.
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: AppEnv.apiBaseUrl,
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 20),
          ),
        );
        final res = await refreshDio.post<Map<String, dynamic>>('/auth/refresh', data: {'refreshToken': refreshToken});
        final body = res.data;
        return (body?['data'] as Map<String, dynamic>?) ?? body;
      },
    ),
  );

  return dio;
});

AppFailure mapDioError(Object error) {
  if (error is AppFailure) return error;
  if (error is DioException) {
    final nested = error.error;
    if (nested is AppFailure) return nested;
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const NetworkFailure();
    }
    final data = error.response?.data;
    if (error.response?.statusCode == 429) {
      final err = data is Map && data['error'] is Map
          ? data['error'] as Map
          : const {};
      // Retry-After header first, else the body's `details.retryAfterSec` (e.g. OTP_COOLDOWN).
      final details = err['details'];
      final seconds = int.tryParse(
            error.response?.headers.value('retry-after') ?? '',
          ) ??
          (details is Map ? (details['retryAfterSec'] as num?)?.toInt() : null);
      return RateLimitFailure(
        (err['message'] as String?) ?? 'Too many requests',
        code: (err['code'] as String?) ?? 'RATE_LIMITED',
        retryAfter: seconds == null || seconds <= 0
            ? null
            : Duration(seconds: seconds),
      );
    }
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      final details = err['details'];
      return ServerFailure(
        (err['message'] as String?) ?? 'Request failed',
        code: err['code'] as String?,
        details: details is Map ? details.cast<String, dynamic>() : null,
      );
    }
    return ServerFailure(error.message ?? 'Request failed');
  }
  return UnknownFailure(error.toString());
}
