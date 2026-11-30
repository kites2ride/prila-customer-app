import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/network/auth_refresh_interceptor.dart';

/// Replays a queue of canned responses, one per request, and records the paths.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.responses);
  final List<int Function(RequestOptions)> responses;
  final seen = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    seen.add(options);
    final code = responses[seen.length - 1 < responses.length ? seen.length - 1 : responses.length - 1](options);
    return ResponseBody.fromString(jsonEncode({'ok': code < 400}), code, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Map<String, String?> store;
  late int refreshCalls;
  late int cleared;

  Dio build(_Adapter adapter, {required Future<Map<String, dynamic>?> Function(String) refresh}) {
    final dio = Dio(BaseOptions(baseUrl: 'http://test', validateStatus: (s) => s != null && s < 400))
      ..httpClientAdapter = adapter;
    dio.interceptors.add(
      AuthRefreshInterceptor(
        dio: dio,
        readRefreshToken: () async => store['refresh'],
        readAccessToken: () async => store['access'],
        saveTokens: (a, r) async {
          store['access'] = a;
          if (r != null) store['refresh'] = r;
        },
        clearSession: () async {
          cleared++;
          store.clear();
        },
        callRefresh: (t) async {
          refreshCalls++;
          return refresh(t);
        },
      ),
    );
    return dio;
  }

  setUp(() {
    store = {'access': 'old', 'refresh': 'r1'};
    refreshCalls = 0;
    cleared = 0;
  });

  test('401 -> one refresh -> the request is replayed once with the new token', () async {
    final adapter = _Adapter([(_) => 401, (_) => 200]);
    final dio = build(adapter, refresh: (_) async => {'accessToken': 'new', 'refreshToken': 'r2'});
    final res = await dio.get<dynamic>('/pilot/rides/active');
    expect(res.statusCode, 200);
    expect(refreshCalls, 1);
    expect(adapter.seen.last.headers['Authorization'], 'Bearer new');
    expect(adapter.seen.last.extra[AuthRefreshInterceptor.retriedKey], true);
    expect(store['refresh'], 'r2');
  });

  test('a replayed request that is still 401 is NOT retried again (no loop)', () async {
    final adapter = _Adapter([(_) => 401]); // always 401
    final dio = build(adapter, refresh: (_) async => {'accessToken': 'new'});
    await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(adapter.seen.length, 2); // original + exactly one replay
    expect(refreshCalls, 1);
  });

  test('parallel 401s share one refresh (lock)', () async {
    final adapter = _Adapter([(o) => o.extra['retried'] == true ? 200 : 401]);
    final gate = Completer<void>();
    final dio = build(adapter, refresh: (_) async {
      await gate.future;
      return {'accessToken': 'new'};
    });
    final calls = Future.wait([dio.get<dynamic>('/a'), dio.get<dynamic>('/b'), dio.get<dynamic>('/c')]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    gate.complete();
    final results = await calls;
    expect(results.map((r) => r.statusCode), everyElement(200));
    expect(refreshCalls, 1);
  });

  test('refresh timeout / 5xx keeps the session (no logout)', () async {
    final adapter = _Adapter([(_) => 401]);
    for (final err in [
      DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionTimeout),
      DioException(requestOptions: RequestOptions(), response: Response(requestOptions: RequestOptions(), statusCode: 503)),
    ]) {
      final dio = build(adapter, refresh: (_) async => throw err);
      await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    }
    expect(cleared, 0);
    expect(store['refresh'], 'r1');
  });

  test('refresh rejected (401/403) ends the session', () async {
    final adapter = _Adapter([(_) => 401]);
    final dio = build(adapter, refresh: (_) async {
      throw DioException(requestOptions: RequestOptions(), response: Response(requestOptions: RequestOptions(), statusCode: 401));
    });
    await expectLater(dio.get<dynamic>('/x'), throwsA(isA<DioException>()));
    expect(cleared, 1);
  });

  test('auth endpoints are never refreshed', () async {
    final adapter = _Adapter([(_) => 401]);
    final dio = build(adapter, refresh: (_) async => {'accessToken': 'new'});
    await expectLater(dio.post<dynamic>('/auth/otp/verify'), throwsA(isA<DioException>()));
    expect(refreshCalls, 0);
  });
}
