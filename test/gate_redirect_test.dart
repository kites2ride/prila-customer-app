// Maintenance / forced-update gates: the rider must leave the gate page once bootstrap refreshes and
// the gate no longer applies, and an active gate page must never bounce with the onboarding rules.
import 'dart:convert';
import 'dart:typed_data';

import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/router/gate_redirect.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/features/gates/presentation/maintenance_page.dart';
import 'package:customer/features/gates/presentation/update_page.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

BootstrapConfig _cfg({bool maintenance = false, String mode = 'none'}) => BootstrapConfig.fromJson({
  'maintenance': {'enabled': maintenance, 'message': 'Back soon'},
  'update': {'mode': mode, 'minBuild': 10, 'latestBuild': 10, 'storeUrl': ''},
});

Uri _u(String s) => Uri.parse(s);

class _OkAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? r, Future<void>? c) async =>
      ResponseBody.fromString(
        jsonEncode({'ok': true, 'data': <String, dynamic>{}}),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _MemStore extends SecureStore {
  _MemStore(this.m);
  final Map<String, String> m;
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> delete(String key) async => m.remove(key);
}

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref, BootstrapConfig initial) {
    state = AsyncValue.data(initial);
  }
  void set(BootstrapConfig cfg) => state = AsyncValue.data(cfg);
  @override
  Future<void> refresh({double? lat, double? lng}) async {}
}

/// Signed-out rider past onboarding: once a gate clears, the normal destination is Login.
Future<_Bootstrap> _pump(WidgetTester tester, BootstrapConfig initial) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.prila.test'))..httpClientAdapter = _OkAdapter();
  late _Bootstrap boot;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        secureStoreProvider.overrideWithValue(_MemStore({SecureStore.permissionsDoneKey: '1'})),
        bootstrapProvider.overrideWith((ref) => boot = _Bootstrap(ref, initial)),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: PrilaTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: ref.watch(appRouterProvider),
        ),
      ),
    ),
  );
  await _settle(tester);
  return boot;
}

/// Answers GET /rides/active with [active]; counts lookups.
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

/// Real session logic, but never starts the 2 s poll (no timers left behind in tests).
class _NoPollSession extends RideSessionController {
  _NoPollSession(super.ref, Map<String, dynamic>? held) {
    state = AsyncValue.data(held);
  }
  @override
  Future<void> watch(String rideId) async {}
}

/// Gate pages behind a minimal router that runs the real [gateRedirect]; `/ride/:id` is a stand-in.
Future<(_Bootstrap, _Rides)> _pumpGate(
  WidgetTester tester, {
  required BootstrapConfig cfg,
  String initial = '/home',
  Map<String, dynamic>? held,
  Map<String, dynamic>? serverActive,
  bool signedIn = true,
}) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.prila.test'))..httpClientAdapter = _OkAdapter();
  final rides = _Rides(serverActive);
  late _Bootstrap boot;
  final container = ProviderContainer(overrides: [
    dioProvider.overrideWithValue(dio),
    secureStoreProvider.overrideWithValue(
      _MemStore({if (signedIn) SecureStore.accessTokenKey: 'token'}),
    ),
    bootstrapProvider.overrideWith((ref) => boot = _Bootstrap(ref, cfg)),
    rideRepositoryProvider.overrideWithValue(rides),
    rideSessionProvider.overrideWith((ref) => _NoPollSession(ref, held)),
  ]);
  addTearDown(container.dispose);
  final refresh = ValueNotifier(0);
  container.listen(bootstrapProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: initial,
    refreshListenable: refresh,
    routes: [
      GoRoute(path: '/home', builder: (_, _) => const Text('home-page')),
      GoRoute(path: '/maintenance', builder: (_, _) => const MaintenancePage()),
      GoRoute(
        path: '/update',
        builder: (_, s) => UpdatePage(requiredUpdate: s.uri.queryParameters['required'] == '1'),
      ),
      GoRoute(path: '/ride/:id', builder: (_, s) => Text('ride-${s.pathParameters['id']}')),
    ],
    redirect: (_, s) => gateRedirect(
      loc: s.matchedLocation,
      uri: s.uri,
      cfg: container.read(bootstrapProvider).valueOrNull,
    )?.location,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: PrilaTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await _settle(tester);
  return (boot, rides);
}

Map<String, dynamic> _ride(String id, String status) => {'id': id, 'status': status};

const _backToRide = Key('gate_back_to_ride');

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  group('gateRedirect', () {
    test('maintenance on: everything goes to /maintenance, which stays', () {
      final cfg = _cfg(maintenance: true);
      expect(gateRedirect(loc: '/home', uri: _u('/home'), cfg: cfg)?.location, '/maintenance');
      final stay = gateRedirect(loc: '/maintenance', uri: _u('/maintenance'), cfg: cfg);
      expect(stay, isNotNull);
      expect(stay!.location, isNull);
    });

    test('maintenance cleared: /maintenance leaves for /splash; no config yet: stays', () {
      expect(gateRedirect(loc: '/maintenance', uri: _u('/maintenance'), cfg: _cfg())?.location, '/splash');
      final stay = gateRedirect(loc: '/maintenance', uri: _u('/maintenance'), cfg: null);
      expect(stay, isNotNull);
      expect(stay!.location, isNull);
    });

    test('required update: gate stays; cleared: /update?required=1 leaves for /splash', () {
      final cfg = _cfg(mode: 'required');
      expect(gateRedirect(loc: '/home', uri: _u('/home'), cfg: cfg)?.location, '/update?required=1');
      final stay = gateRedirect(loc: '/update', uri: _u('/update?required=1'), cfg: cfg);
      expect(stay, isNotNull);
      expect(stay!.location, isNull);
      expect(gateRedirect(loc: '/update', uri: _u('/update?required=1'), cfg: _cfg())?.location, '/splash');
    });

    test('live-trip screens are never gated (tracking hosts SOS; chat with the pilot)', () {
      for (final cfg in [_cfg(maintenance: true), _cfg(mode: 'required')]) {
        expect(gateRedirect(loc: '/ride/r1', uri: _u('/ride/r1'), cfg: cfg), isNull);
        expect(gateRedirect(loc: '/ride/r1/chat', uri: _u('/ride/r1/chat'), cfg: cfg), isNull);
      }
    });

    test('everything else stays gated, including rating (after the trip)', () {
      final m = _cfg(maintenance: true);
      expect(gateRedirect(loc: '/ride/r1/rate', uri: _u('/ride/r1/rate'), cfg: m)?.location, '/maintenance');
      expect(gateRedirect(loc: '/trip/r1', uri: _u('/trip/r1'), cfg: m)?.location, '/maintenance');
      expect(
        gateRedirect(loc: '/ride/r1/rate', uri: _u('/ride/r1/rate'), cfg: _cfg(mode: 'required'))?.location,
        '/update?required=1',
      );
      expect(isLiveRideRoute('/ride'), isFalse);
      expect(isLiveRideRoute('/ride/'), isFalse);
      expect(isLiveRideRoute('/rides'), isFalse);
    });

    test('no gate: normal rules run', () {
      expect(gateRedirect(loc: '/home', uri: _u('/home'), cfg: _cfg()), isNull);
      expect(gateRedirect(loc: '/update', uri: _u('/update'), cfg: _cfg(mode: 'optional')), isNull);
    });
  });

  testWidgets('maintenance page is left when a bootstrap refresh clears the flag', (tester) async {
    final boot = await _pump(tester, _cfg(maintenance: true));
    expect(find.byType(MaintenancePage), findsOneWidget);

    boot.set(_cfg());
    await _settle(tester);
    expect(find.byType(MaintenancePage), findsNothing);
    expect(find.byType(PhoneLoginPage), findsOneWidget);
  });

  testWidgets('forced-update page is left when a bootstrap refresh clears required mode', (tester) async {
    final boot = await _pump(tester, _cfg(mode: 'required'));
    expect(find.byType(UpdatePage), findsOneWidget);

    boot.set(_cfg());
    await _settle(tester);
    expect(find.byType(UpdatePage), findsNothing);
    expect(find.byType(PhoneLoginPage), findsOneWidget);
  });

  group('gate during a live ride', () {
    testWidgets('maintenance turns on mid-ride: the tracking screen stays', (tester) async {
      final (boot, _) = await _pumpGate(tester, cfg: _cfg(), initial: '/ride/r1', held: _ride('r1', 'in_progress'));
      expect(find.text('ride-r1'), findsOneWidget);

      boot.set(_cfg(maintenance: true));
      await _settle(tester);
      expect(find.text('ride-r1'), findsOneWidget);
      expect(find.byType(MaintenancePage), findsNothing);

      boot.set(_cfg(mode: 'required'));
      await _settle(tester);
      expect(find.text('ride-r1'), findsOneWidget);
      expect(find.byType(UpdatePage), findsNothing);
    });

    testWidgets('rider on Home is gated, but "Back to your ride" reaches the live ride', (tester) async {
      await _pumpGate(tester, cfg: _cfg(maintenance: true), held: _ride('r1', 'pilot_arriving'));
      expect(find.byType(MaintenancePage), findsOneWidget);
      expect(find.text('Back to your ride'), findsOneWidget);

      await tester.tap(find.byKey(_backToRide));
      await _settle(tester);
      expect(find.text('ride-r1'), findsOneWidget);
      expect(find.byType(MaintenancePage), findsNothing);
    });

    testWidgets('cold start during maintenance: the live ride is looked up and reachable', (tester) async {
      final (_, rides) = await _pumpGate(
        tester,
        cfg: _cfg(maintenance: true),
        serverActive: _ride('r9', 'searching'),
      );
      expect(rides.actives, 1);
      await tester.tap(find.byKey(_backToRide));
      await _settle(tester);
      expect(find.text('ride-r9'), findsOneWidget);
    });

    testWidgets('forced update offers the live ride too', (tester) async {
      await _pumpGate(tester, cfg: _cfg(mode: 'required'), serverActive: _ride('r2', 'pilot_assigned'));
      expect(find.byType(UpdatePage), findsOneWidget);
      await tester.tap(find.byKey(_backToRide));
      await _settle(tester);
      expect(find.text('ride-r2'), findsOneWidget);
    });

    testWidgets('no button without a live ride (finished ride held / signed out)', (tester) async {
      await _pumpGate(tester, cfg: _cfg(maintenance: true), held: _ride('r1', 'completed'));
      expect(find.byType(MaintenancePage), findsOneWidget);
      expect(find.byKey(_backToRide), findsNothing);
    });

    testWidgets('signed out: no active-ride lookup, no button', (tester) async {
      final (_, rides) = await _pumpGate(
        tester,
        cfg: _cfg(maintenance: true),
        serverActive: _ride('r1', 'in_progress'),
        signedIn: false,
      );
      expect(rides.actives, 0);
      expect(find.byKey(_backToRide), findsNothing);
    });
  });
}
