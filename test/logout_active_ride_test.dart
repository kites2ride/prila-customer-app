// Logout during a live ride: blocked (same rule as the pilot app), so tracking, SOS and the pilot's
// contact are never lost mid-trip. Account deletion (server-refused mid-ride) is not blocked locally.
import 'dart:async';
import 'dart:typed_data';

import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/auth_refresh_interceptor.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/application/rider_logout.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Mem extends SecureStore {
  final m = <String, String>{};
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> delete(String key) async => m.remove(key);
}

class _Auth extends AuthRepository {
  _Auth({this.signedIn = true}) : super(Dio(), _Mem());
  bool signedIn;
  var logouts = 0;
  @override
  Future<void> logout() async => logouts++;
  @override
  Future<bool> hasSession() async => signedIn;
}

class _Rides implements RideRepository {
  _Rides(this.activeAnswer, {this.answer});
  final Map<String, dynamic>? activeAnswer;

  /// Replaces [activeAnswer]: a failure, a slow reply…
  Future<Map<String, dynamic>?> Function()? answer;
  var actives = 0;
  @override
  Future<Map<String, dynamic>?> active() async {
    actives++;
    return answer == null ? activeAnswer : answer!();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Real session logic without the 2 s poll. [failed]: the last active-ride lookup errored.
class _Session extends RideSessionController {
  _Session(super.ref, Map<String, dynamic>? held, {bool failed = false}) {
    state = failed ? AsyncValue.error(Exception('offline'), StackTrace.empty) : AsyncValue.data(held);
  }
  @override
  Future<void> watch(String rideId) async {}
}

class _Photos extends PickerCache {
  var sweeps = 0;
  @override
  Future<void> sweep() async => sweeps++;
}

/// Answers every request with [status].
class _Status implements HttpClientAdapter {
  _Status(this.status);
  final int status;
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async =>
      ResponseBody.fromString(
        '{"ok":false,"error":{"code":"UNAUTHORIZED","message":"x"}}',
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _ride(String status) => {'id': 'r1', 'status': status};

const _live = ['requested', 'searching', 'pilot_assigned', 'pilot_arriving', 'pilot_arrived', 'in_progress'];

void main() {
  ProviderContainer container({
    Map<String, dynamic>? held,
    bool failed = false,
    Map<String, dynamic>? server,
    Future<Map<String, dynamic>?> Function()? answer,
    _Auth? auth,
  }) {
    final c = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(auth ?? _Auth()),
      rideRepositoryProvider.overrideWithValue(_Rides(server, answer: answer)),
      pickerCacheProvider.overrideWithValue(_Photos()),
      rideSessionProvider.overrideWith((ref) => _Session(ref, held, failed: failed)),
    ]);
    addTearDown(c.dispose);
    return c;
  }

  _Auth auth(ProviderContainer c) => c.read(authRepositoryProvider) as _Auth;

  group('RiderLogoutFlow', () {
    for (final status in _live) {
      test('blocked while the ride is $status: no sign-out call', () async {
        final c = container(held: _ride(status));
        expect(c.read(riderLogoutFlowProvider).rideIsActive(), isTrue);
        expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.blockedActiveRide);
        expect(auth(c).logouts, 0);
      });
    }

    test('allowed with no ride, or a finished one', () async {
      for (final held in [null, _ride('completed'), _ride('cancelled_by_pilot'), _ride('no_pilot_found')]) {
        final c = container(held: held);
        expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.signedOut);
        expect(auth(c).logouts, 1);
      }
    });

    test('last lookup failed (network glitch): asks the server again and blocks a live ride', () async {
      final c = container(failed: true, server: _ride('in_progress'));
      expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.blockedActiveRide);
      expect((c.read(rideRepositoryProvider) as _Rides).actives, 1);
      expect(auth(c).logouts, 0);
    });

    test('last lookup failed and the server has no ride: signs out', () async {
      final c = container(failed: true);
      expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.signedOut);
      expect(auth(c).logouts, 1);
    });

    test('force (account already deleted server-side) is never blocked', () async {
      final c = container(held: _ride('in_progress'));
      expect(await c.read(riderLogoutFlowProvider).run(force: true), RiderLogoutResult.signedOut);
      expect(auth(c).logouts, 1);
      expect((c.read(rideRepositoryProvider) as _Rides).actives, 0, reason: 'no check at all');
      expect((c.read(pickerCacheProvider) as _Photos).sweeps, 1);
    });

    test('nothing known locally: the live check still runs, blocks a live ride and picks it up', () async {
      final c = container(server: _ride('searching'));
      expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.blockedActiveRide);
      expect(auth(c).logouts, 0);
      expect(c.read(rideSessionProvider).valueOrNull?['id'], 'r1');
    });

    test('check fails: refused, still signed in, the held state is not replaced', () async {
      for (final e in [const NetworkFailure(), const ServerFailure('boom'), StateError('x')]) {
        final c = container(held: _ride('completed'), answer: () async => throw e);
        expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.checkFailed);
        expect(auth(c).logouts, 0);
        expect((c.read(pickerCacheProvider) as _Photos).sweeps, 0);
        expect(c.read(rideSessionProvider).valueOrNull?['status'], 'completed');
      }
    });

    testWidgets('check times out: refused after 5 s; a late answer still picks the ride up', (tester) async {
      final reply = Completer<Map<String, dynamic>?>();
      final c = container(answer: () => reply.future);
      RiderLogoutResult? result;
      unawaited(c.read(riderLogoutFlowProvider).run().then((r) => result = r));
      await tester.pump(const Duration(seconds: 4));
      expect(result, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(result, RiderLogoutResult.checkFailed);
      expect(auth(c).logouts, 0);
      reply.complete(_ride('in_progress'));
      await tester.pump();
      expect(c.read(riderLogoutFlowProvider).rideIsActive(), isTrue);
    });

    test('first lookup still in flight looks like "no ride": the logout check decides', () async {
      final first = Completer<Map<String, dynamic>?>();
      final replies = [first.future, Future.value(_ride('pilot_assigned'))];
      final c = container(answer: () => replies.removeAt(0));
      final startup = c.read(rideSessionProvider.notifier).refreshActive();
      expect(c.read(riderLogoutFlowProvider).rideIsActive(), isFalse);
      expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.blockedActiveRide);
      expect(auth(c).logouts, 0);
      first.complete(_ride('pilot_assigned'));
      await startup;
    });

    test('session over: signs out without asking for a retry', () async {
      final gone = container(held: _ride('in_progress'), auth: _Auth(signedIn: false));
      expect(await gone.read(riderLogoutFlowProvider).blockedByKnownRide(), isFalse);
      expect(await gone.read(riderLogoutFlowProvider).run(), RiderLogoutResult.signedOut);

      for (final e in [const UnauthorizedFailure(), const ServerFailure('x', code: 'ACCOUNT_SUSPENDED')]) {
        final c = container(answer: () async => throw e);
        expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.signedOut);
        expect(auth(c).logouts, 1);
      }

      // The refresh token is rejected during the check: the interceptor clears the session.
      final a = _Auth();
      final c = container(
        auth: a,
        answer: () async {
          a.signedIn = false;
          throw const ServerFailure('Invalid or missing token', code: 'UNAUTHORIZED');
        },
      );
      expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.signedOut);
    });

    test('401 while the token refresh cannot reach the server is not "session over"', () async {
      final c = container(answer: () async => throw const ServerFailure('x', code: 'UNAUTHORIZED'));
      expect(await c.read(riderLogoutFlowProvider).run(), RiderLogoutResult.checkFailed);
      expect(auth(c).logouts, 0);
    });
  });

  group('RideRepository.active on 401', () {
    Future<Object> failure({required bool refreshWorks}) async {
      final dio = Dio(BaseOptions(baseUrl: 'https://x.test'))..httpClientAdapter = _Status(401);
      dio.interceptors.add(AuthRefreshInterceptor(
        dio: dio,
        readRefreshToken: () async => 'r',
        readAccessToken: () async => 'a',
        saveTokens: (_, _) async {},
        clearSession: () async {},
        callRefresh: (_) async => refreshWorks
            ? {'accessToken': 'new'}
            : throw DioException.connectionError(requestOptions: RequestOptions(), reason: 'offline'),
      ));
      try {
        await RideRepository(dio).active();
      } catch (e) {
        return e;
      }
      return 'no error';
    }

    test('still refused with a fresh token: unauthorized', () async {
      expect(await failure(refreshWorks: true), isA<UnauthorizedFailure>());
    });

    test('refresh unreachable: a plain failure', () async {
      expect(await failure(refreshWorks: false), isA<ServerFailure>());
    });
  });

  group('Settings → Logout', () {
    Future<_Auth> pump(
      WidgetTester tester,
      Map<String, dynamic>? held, {
      Locale locale = const Locale('en'),
      Future<Map<String, dynamic>?> Function()? answer,
    }) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final a = _Auth();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          secureStoreProvider.overrideWithValue(_Mem()),
          authRepositoryProvider.overrideWithValue(a),
          rideRepositoryProvider.overrideWithValue(_Rides(null, answer: answer)),
          rideSessionProvider.overrideWith((ref) => _Session(ref, held)),
        ],
        child: MaterialApp(
          theme: PrilaTheme.light(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsPage(),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      return a;
    }

    testWidgets('during a live ride: snackbar, no confirm dialog, still signed in', (tester) async {
      final a = await pump(tester, _ride('pilot_arrived'));
      await tester.tap(find.byKey(const ValueKey('settings-logout')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('You have a ride in progress. Finish or cancel it before logging out.'), findsOneWidget);
      expect(find.text('Log out?'), findsNothing);
      expect(a.logouts, 0);
    });

    testWidgets('no live ride: the confirm dialog opens as before', (tester) async {
      final a = await pump(tester, _ride('completed'));
      await tester.tap(find.byKey(const ValueKey('settings-logout')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(a.logouts, 0);
    });

    for (final (lang, action, message) in [
      ('en', 'Logout', "We couldn't check if you have a live ride. Check your internet connection and try again."),
      ('te', 'లాగౌట్', 'మీకు రైడ్ కొనసాగుతోందో లేదో చూడలేకపోయాం. మీ ఇంటర్నెట్ కనెక్షన్ చూసి మళ్లీ ప్రయత్నించండి.'),
    ]) {
      testWidgets('offline ($lang): says it could not check, still signed in', (tester) async {
        final a = await pump(tester, null, locale: Locale(lang), answer: () async => throw const NetworkFailure());
        await tester.tap(find.byKey(const ValueKey('settings-logout')));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.widgetWithText(TextButton, action));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(message), findsOneWidget);
        expect(a.logouts, 0);
      });
    }
  });
}
