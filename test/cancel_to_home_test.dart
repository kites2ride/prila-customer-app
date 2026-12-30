// ignore_for_file: depend_on_referenced_packages
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Poll answers are held open by the test, so a response can be "in flight" while state changes.
class _Repo implements RideRepository {
  _Repo(this.ride);
  Map<String, dynamic> ride;
  final pending = <Completer<Map<String, dynamic>>>[];
  var gets = 0;
  var actives = 0;
  var cancels = 0;
  bool holdGets = false;
  Map<String, dynamic>? activeAnswer;

  @override
  Future<Map<String, dynamic>> get(String id) {
    gets++;
    if (!holdGets) return Future.value(ride);
    final c = Completer<Map<String, dynamic>>();
    pending.add(c);
    return c.future;
  }

  @override
  Future<Map<String, dynamic>?> active() async {
    actives++;
    return activeAnswer;
  }

  @override
  Future<Map<String, dynamic>> cancel(String id, String reasonCode, {String? reasonText, bool rematch = false}) async {
    cancels++;
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(BootstrapConfig.fromJson(const {}));
  }
}

/// Holds a fixed state and never polls (for the "no ride held" view).
class _StillSession extends RideSessionController {
  _StillSession(super.ref, Map<String, dynamic>? ride) {
    state = AsyncValue.data(ride);
  }
  @override
  Future<void> watch(String rideId) async {}
}

/// Native map stand-in: paints a box, every call is a no-op.
class _FakeMaps with MockPlatformInterfaceMixin implements GoogleMapsFlutterPlatform {
  final _created = <int>{};
  @override
  Widget buildViewWithConfiguration(
    int creationId,
    PlatformViewCreatedCallback onPlatformViewCreated, {
    required MapWidgetConfiguration widgetConfiguration,
    MapConfiguration mapConfiguration = const MapConfiguration(),
    MapObjects mapObjects = const MapObjects(),
  }) {
    if (_created.add(creationId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onPlatformViewCreated(creationId));
    }
    return const ColoredBox(color: Color(0xFFE6E2D8));
  }

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName.toString().contains('"on')) return const Stream<Never>.empty();
    return Future<void>.value();
  }
}

Map<String, dynamic> _ride({String status = 'pilot_arriving', String updatedAt = '2026-01-01T10:00:00Z'}) => {
      'id': 'r1',
      'status': status,
      'updatedAt': updatedAt,
      'serviceType': 'bike',
      'pickup': {'name': 'Ameerpet'},
      'drop': {'name': 'Madhapur'},
    };

Future<void> _pumpPage(WidgetTester tester, {required List<Override> overrides, Brightness brightness = Brightness.light}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/ride/r1',
    routes: [
      GoRoute(path: '/home', builder: (_, _) => const Scaffold(body: Text('HOME'))),
      GoRoute(path: '/ride/:id', builder: (_, s) => RideTrackingPage(rideId: s.pathParameters['id']!)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [bootstrapProvider.overrideWith((ref) => _Bootstrap(ref)), ...overrides],
      child: MaterialApp.router(
        theme: brightness == Brightness.dark ? PrilaTheme.dark() : PrilaTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
}

void main() {
  setUpAll(() => GoogleMapsFlutterPlatform.instance = _FakeMaps());

  group('session: a late poll answer never overwrites the ride we just ended', () {
    testWidgets('markTerminalLocal stops polling and drops the in-flight poll response', (tester) async {
      final repo = _Repo(_ride());
      final c = ProviderContainer(overrides: [rideRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      final session = c.read(rideSessionProvider.notifier);

      await session.watch('r1');
      expect(c.read(rideSessionProvider).valueOrNull?['status'], 'pilot_arriving');

      // Next 2 s tick goes out and is still waiting on the network.
      repo.holdGets = true;
      await tester.pump(const Duration(seconds: 2));
      expect(repo.pending, hasLength(1));

      session.markTerminalLocal('r1', 'cancelled_by_rider');
      final ended = c.read(rideSessionProvider).valueOrNull!;
      expect(ended['status'], 'cancelled_by_rider');
      expect(ended['pickup'], {'name': 'Ameerpet'}, reason: 'fields stay so the screen never redraws empty');
      expect(kTerminalRideStatuses.contains(ended['status']), isTrue);

      // The old answer lands late, even with a newer timestamp: it must be ignored.
      repo.pending.single.complete(_ride(updatedAt: '2099-01-01T00:00:00Z'));
      await tester.pump();
      expect(c.read(rideSessionProvider).valueOrNull?['status'], 'cancelled_by_rider');

      // No more polling.
      final before = repo.gets;
      await tester.pump(const Duration(seconds: 10));
      expect(repo.gets, before);
      expect(c.read(rideReconnectingProvider), isFalse);
    });

    testWidgets('markTerminalLocal leaves a different ride (or nothing) untouched', (tester) async {
      final repo = _Repo(_ride());
      final c = ProviderContainer(overrides: [rideRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      final session = c.read(rideSessionProvider.notifier);

      session.markTerminalLocal('r1', 'cancelled_by_rider');
      expect(c.read(rideSessionProvider).valueOrNull, isNull);

      await session.watch('r1');
      session.markTerminalLocal('other', 'cancelled_by_rider');
      expect(c.read(rideSessionProvider).valueOrNull?['status'], 'pilot_arriving');
      expect(c.read(rideSessionProvider).valueOrNull?['id'], 'r1');
    });

    testWidgets('refreshActive() -> no active ride also drops the in-flight poll response', (tester) async {
      final repo = _Repo(_ride());
      final c = ProviderContainer(overrides: [rideRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      final session = c.read(rideSessionProvider.notifier);

      await session.watch('r1');
      repo.holdGets = true;
      await tester.pump(const Duration(seconds: 2));
      expect(repo.pending, hasLength(1));

      repo.activeAnswer = null;
      await session.refreshActive();
      expect(c.read(rideSessionProvider).valueOrNull, isNull);

      repo.pending.single.complete(_ride());
      await tester.pump();
      expect(c.read(rideSessionProvider).valueOrNull, isNull, reason: 'the old watch() must not bring the ride back');

      final before = repo.gets;
      await tester.pump(const Duration(seconds: 10));
      expect(repo.gets, before);
    });
  });

  group('tracking screen', () {
    for (final b in Brightness.values) {
      testWidgets('no ride held ($b): flat wait, no "—" fields, no Cancel button', (tester) async {
        final repo = _Repo(_ride());
        await _pumpPage(
          tester,
          brightness: b,
          overrides: [
            rideRepositoryProvider.overrideWithValue(repo),
            rideSessionProvider.overrideWith((ref) => _StillSession(ref, null)),
          ],
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('—'), findsNothing);
        expect(find.text('Cancel ride'), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('cancel goes Home at once: no awaited refresh, never the "—" panel, polling stops', (tester) async {
      final repo = _Repo(_ride());
      await _pumpPage(tester, overrides: [rideRepositoryProvider.overrideWithValue(repo)]);
      await tester.pump(); // initState -> watch('r1') -> first poll applies the ride
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Cancel ride'), findsOneWidget);

      await tester.tap(find.text('Cancel ride'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan changed / Ride no longer needed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, cancel ride'));

      // Walk every frame of sheet close + route change: the empty "—" panel must never appear.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        expect(find.text('—'), findsNothing, reason: 'frame $i');
      }
      await tester.pumpAndSettle();

      expect(repo.cancels, 1);
      expect(find.text('HOME'), findsOneWidget);
      expect(repo.actives, 0, reason: 'navigation is not blocked on GET /rides/active');
      final container = ProviderScope.containerOf(tester.element(find.text('HOME')));
      expect(container.read(rideSessionProvider).valueOrNull?['status'], 'cancelled_by_rider');

      final before = repo.gets;
      await tester.pump(const Duration(seconds: 10));
      expect(repo.gets, before, reason: 'polling stopped');
      await tester.pumpAndSettle(const Duration(seconds: 5)); // let the snackbar time out
    });
  });
}
