// Logout during a live ride: blocked (same rule as the pilot app), so tracking, SOS and the pilot's
// contact are never lost mid-trip. Account deletion (server-refused mid-ride) is not blocked locally.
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
  _Auth() : super(Dio(), _Mem());
  var logouts = 0;
  @override
  Future<void> logout() async => logouts++;
  @override
  Future<bool> hasSession() async => true;
}

class _Rides implements RideRepository {
  _Rides(this.activeAnswer);
  final Map<String, dynamic>? activeAnswer;
  var actives = 0;
  @override
  Future<Map<String, dynamic>?> active() async {
    actives++;
    return activeAnswer;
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

Map<String, dynamic> _ride(String status) => {'id': 'r1', 'status': status};

const _live = ['requested', 'searching', 'pilot_assigned', 'pilot_arriving', 'pilot_arrived', 'in_progress'];

void main() {
  ProviderContainer container({Map<String, dynamic>? held, bool failed = false, Map<String, dynamic>? server}) {
    final c = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(_Auth()),
      rideRepositoryProvider.overrideWithValue(_Rides(server)),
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
    });
  });

  group('Settings → Logout', () {
    Future<_Auth> pump(WidgetTester tester, Map<String, dynamic>? held) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final a = _Auth();
      await tester.pumpWidget(ProviderScope(
        overrides: [
          secureStoreProvider.overrideWithValue(_Mem()),
          authRepositoryProvider.overrideWithValue(a),
          rideRepositoryProvider.overrideWithValue(_Rides(null)),
          rideSessionProvider.overrideWith((ref) => _Session(ref, held)),
        ],
        child: MaterialApp(
          theme: PrilaTheme.light(),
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
  });
}
