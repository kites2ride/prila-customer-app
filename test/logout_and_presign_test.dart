import 'dart:async';
import 'dart:typed_data';

import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/student/data/student_repository.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Mem extends SecureStore {
  final m = <String, String>{};
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> delete(String key) async => m.remove(key);
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.onFetch);
  final Future<ResponseBody> Function(RequestOptions) onFetch;
  final seen = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) {
    seen.add(o);
    return onFetch(o);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  Future<_Mem> seeded() async => _Mem()
    ..m[SecureStore.accessTokenKey] = 'access-token-value'
    ..m[SecureStore.refreshTokenKey] = 'refresh-token-value-123'
    ..m[SecureStore.phoneKey] = '9123456789';

  test('logout posts the refresh token to /auth/logout, then clears the session', () async {
    final store = await seeded();
    final adapter = _Adapter((_) async => ResponseBody.fromString('{"ok":true}', 200, headers: {
          Headers.contentTypeHeader: ['application/json'],
        }));
    final dio = Dio()..httpClientAdapter = adapter;
    await AuthRepository(dio, store).logout();
    final call = adapter.seen.firstWhere((o) => o.path == '/auth/logout');
    expect(call.data, {'refreshToken': 'refresh-token-value-123'});
    expect(store.m, isEmpty);
  });

  test('logout still clears local state when the API call throws', () async {
    final store = await seeded();
    final dio = Dio()
      ..httpClientAdapter = _Adapter((o) async => throw DioException(requestOptions: o, type: DioExceptionType.connectionError));
    await AuthRepository(dio, store).logout();
    expect(store.m.containsKey(SecureStore.accessTokenKey), isFalse);
    expect(store.m.containsKey(SecureStore.refreshTokenKey), isFalse);
  });

  test('logout does not hang on a stalled server', () async {
    final store = await seeded();
    final dio = Dio()..httpClientAdapter = _Adapter((_) => Completer<ResponseBody>().future);
    await AuthRepository(dio, store).logout().timeout(const Duration(seconds: 12));
    expect(store.m, isEmpty);
  });

  test('presign body carries sizeBytes (student folder)', () {
    final b = StudentRepository.presignBody(type: 'image/png', ext: 'png', sizeBytes: 1234);
    expect(b['sizeBytes'], 1234);
    expect(b['folder'], 'student');
    expect(b['extension'], 'png');
    expect(StudentRepository.presignBody(type: 'image/jpeg', ext: 'heic', sizeBytes: 1)['extension'], 'jpg');
  });

  testWidgets('PAYMENT_METHOD_UNAVAILABLE text exists in EN and TE', (tester) async {
    for (final loc in const [Locale('en'), Locale('te')]) {
      final l = await AppLocalizations.delegate.load(loc);
      expect(l.paymentMethodUnavailable, isNotEmpty);
    }
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final te = await AppLocalizations.delegate.load(const Locale('te'));
    expect(en.paymentMethodUnavailable, isNot(te.paymentMethodUnavailable));
    expect(const NetworkFailure(), isA<AppFailure>());
  });
}
