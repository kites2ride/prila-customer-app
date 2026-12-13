import 'dart:async';

import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/location_status_banner.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:customer/services/location_status_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class FakeGateway implements LocationGateway {
  bool enabled = true;
  LocationPermission perm = LocationPermission.whileInUse;
  int openedLocation = 0, openedApp = 0, requested = 0;
  final ctrl = StreamController<bool>.broadcast();

  @override
  Future<bool> serviceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => perm;
  @override
  Future<LocationPermission> requestPermission() async {
    requested++;
    return perm;
  }

  @override
  Future<void> openLocationSettings() async => openedLocation++;
  @override
  Future<void> openAppSettings() async => openedApp++;
  @override
  Stream<bool> serviceStatus() => ctrl.stream;
}

LocationStatusController make(FakeGateway g, {bool Function()? resumed}) =>
    LocationStatusController(
      gateway: g,
      isResumed: resumed ?? () => true,
      observeLifecycle: false,
    );

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('GPS off while paused updates state silently, launches nothing', () async {
    final g = FakeGateway();
    final c = make(g, resumed: () => false);
    await settle();
    c.onLifecycle(AppLifecycleState.paused);
    expect(c.listening, isFalse); // stream listener cancelled in background
    c.handleServiceStatus(false);
    await settle();
    expect(c.state.issue, LocationIssue.serviceOff);
    expect(g.openedLocation, 0);
    expect(g.openedApp, 0);
    expect(g.requested, 0);
    await c.onBannerTap(); // even a tap is ignored when not resumed
    expect(g.openedLocation, 0);
    c.dispose();
  });

  test('tap while resumed opens settings; recovery bumps counter once', () async {
    final g = FakeGateway()..enabled = false;
    final c = make(g);
    await settle();
    expect(c.state.issue, LocationIssue.serviceOff);
    await c.onBannerTap();
    expect(g.openedLocation, 1);
    g.enabled = true;
    c.onLifecycle(AppLifecycleState.resumed);
    await settle();
    expect(c.state.issue, LocationIssue.none);
    expect(c.state.recoveries, 1);
    c.dispose();
  });

  test('permission denied requests; denied forever opens app settings', () async {
    final g = FakeGateway()..perm = LocationPermission.denied;
    final c = make(g);
    await settle();
    expect(c.state.issue, LocationIssue.permissionDenied);
    g.perm = LocationPermission.deniedForever;
    await c.onBannerTap();
    expect(g.requested, 1);
    expect(g.openedApp, 1);
    c.dispose();
  });

  Widget host(FakeGateway g, LocationStatusController c) => ProviderScope(
    overrides: [locationStatusProvider.overrideWith((_) => c)],
    child: MaterialApp(
      theme: PrilaTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: LocationStatusBanner()),
    ),
  );

  testWidgets('resume with GPS off shows banner; GPS on clears it', (t) async {
    final g = FakeGateway()..enabled = false;
    final c = make(g);
    await t.pumpWidget(host(g, c));
    await t.pump();
    expect(find.text('Location is off · Tap to enable for accurate pickup'), findsOneWidget);

    g.enabled = true;
    c.onLifecycle(AppLifecycleState.paused);
    c.onLifecycle(AppLifecycleState.resumed);
    await t.pump();
    await t.pump();
    expect(find.textContaining('Location is off'), findsNothing);
  });

  testWidgets('permission banner text and tap', (t) async {
    final g = FakeGateway()..perm = LocationPermission.denied;
    final c = make(g);
    await t.pumpWidget(host(g, c));
    await t.pump();
    expect(find.text('Location permission off · Tap to allow'), findsOneWidget);
    await t.tap(find.byType(LocationStatusBanner));
    await t.pump();
    expect(g.requested, 1);
  });
}
