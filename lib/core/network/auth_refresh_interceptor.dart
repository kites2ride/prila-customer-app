import 'dart:async';

import 'package:dio/dio.dart';
import 'package:customer/core/errors/app_failure.dart';

/// 401 handling shared by every request:
///  - ONE token refresh at a time (all other 401s wait for it: the refresh lock),
///  - each request is retried at most once (`extra['retried'] = true`), so a request that keeps
///    answering 401 can never loop,
///  - only an explicit rejection (400 / 401 / 403 from /auth/refresh) ends the session. A timeout,
///    no signal or a 5xx while refreshing keeps the tokens, so a pilot on weak 4G is never logged out.
class AuthRefreshInterceptor extends Interceptor {
  AuthRefreshInterceptor({
    required this.dio,
    required this.readRefreshToken,
    required this.readAccessToken,
    required this.saveTokens,
    required this.clearSession,
    required this.callRefresh,
  });

  /// The client that sent the request (used to replay it).
  final Dio dio;
  final Future<String?> Function() readRefreshToken;
  final Future<String?> Function() readAccessToken;
  final Future<void> Function(String access, String? refresh) saveTokens;
  final Future<void> Function() clearSession;

  /// POST /auth/refresh with the refresh token. Returns `{accessToken, refreshToken?}`.
  final Future<Map<String, dynamic>?> Function(String refreshToken) callRefresh;

  Future<void>? _refreshing;

  /// Marker on a replayed request.
  static const retriedKey = 'retried';

  Future<void> _refresh() async {
    try {
      final refresh = await readRefreshToken();
      if (refresh == null || refresh.isEmpty) throw const UnauthorizedFailure();
      final payload = await callRefresh(refresh);
      final access = payload?['accessToken'] as String?;
      if (access == null) throw const UnauthorizedFailure();
      await saveTokens(access, payload?['refreshToken'] as String?);
    } catch (e) {
      final rejected = e is UnauthorizedFailure ||
          (e is DioException && const {400, 401, 403}.contains(e.response?.statusCode));
      if (rejected) await clearSession();
      throw rejected ? const UnauthorizedFailure() : const NetworkFailure();
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final eligible = err.response?.statusCode == 401 &&
        !req.path.contains('/auth/') &&
        req.extra[retriedKey] != true;
    if (!eligible) return handler.next(err);

    // Join the refresh already running, or start it.
    final running = _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
    try {
      await running;
    } catch (_) {
      return handler.next(err);
    }

    final token = await readAccessToken();
    req.headers['Authorization'] = 'Bearer $token';
    req.extra[retriedKey] = true;
    try {
      handler.resolve(await dio.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    } catch (_) {
      handler.next(err);
    }
  }
}
