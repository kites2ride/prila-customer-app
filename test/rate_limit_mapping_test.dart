import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException _http(int status, {Map<String, dynamic>? body, Map<String, List<String>>? headers}) {
  final req = RequestOptions(path: '/auth/otp/request');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: status, data: body, headers: Headers.fromMap(headers ?? {})),
  );
}

void main() {
  test('HTTP 429 maps to RateLimitFailure with the Retry-After seconds', () {
    final f = mapDioError(
      _http(
        429,
        body: {
          'ok': false,
          'error': {'code': 'RATE_LIMITED', 'message': 'Too many requests. Please slow down.'},
        },
        headers: {
          'retry-after': ['42'],
        },
      ),
    );
    expect(f, isA<RateLimitFailure>());
    expect((f as RateLimitFailure).retryAfter, const Duration(seconds: 42));
    expect(f.code, 'RATE_LIMITED');
  });

  test('HTTP 429 without a usable Retry-After (or body) still maps, with no retryAfter', () {
    final f = mapDioError(_http(429, headers: {'retry-after': ['soon']}));
    expect(f, isA<RateLimitFailure>());
    expect((f as RateLimitFailure).retryAfter, isNull);
  });

  test('the hourly per-phone limit (429 OTP_REQUEST_LIMIT) keeps its code', () {
    final f = mapDioError(
      _http(429, body: {'ok': false, 'error': {'code': 'OTP_REQUEST_LIMIT', 'message': 'Too many OTP requests. Try again later.'}}),
    );
    expect(f, isA<RateLimitFailure>());
    expect(f.code, 'OTP_REQUEST_LIMIT');
  });

  test('other HTTP errors are unaffected', () {
    final f = mapDioError(_http(400, body: {'ok': false, 'error': {'code': 'BAD_REQUEST', 'message': 'Invalid'}}));
    expect(f, isA<ServerFailure>());
  });
}
