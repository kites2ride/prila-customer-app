import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/features/safety/data/sos_repository.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/l10n/app_localizations.dart';

import 'helpers/support_fakes.dart';

const _fix = SosFix(lat: 17.4, lng: 78.4, accuracyMeters: 12);
const _contact = RiderProfile(emergencyName: 'Lakshmi', emergencyPhone: '9876543210');

Widget _host({
  required FakeLauncher launcher,
  SosRepository? repo,
  RiderProfile? profile,
  Locale locale = const Locale('en'),
}) => ProviderScope(
  key: UniqueKey(),
  overrides: [
    supportConfigProvider.overrideWith(() => FixedSupportConfig(const SupportConfig(phone: '+919000000001'))),
    externalLauncherProvider.overrideWithValue(launcher),
    sosLocatorProvider.overrideWithValue(FakeLocator(const SosLocationResult.ok(_fix))),
    sosRepositoryProvider.overrideWithValue(repo ?? FakeSosRepository()),
    secureStoreProvider.overrideWithValue(MemSecureStore(profile)),
  ],
  child: MaterialApp(
    theme: PrilaTheme.light(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(
      body: Builder(
        builder: (c) => TextButton(
          onPressed: () => showSosSheet(c, rideId: 'r1', pilotName: 'Ravi Kumar', vehicleNumber: 'TS09AB1234'),
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('trigger 200 / 201 and status', () {
    for (final status in [200, 201]) {
      for (final alertStatus in ['OPEN', 'open', 'Open']) {
        test('repository: HTTP $status with status "$alertStatus" is success', () async {
          final adapter = FakeSosAdapter(status, '{"id":"abc123","status":"$alertStatus","mapsUrl":"https://www.google.com/maps?q=17.4,78.4"}');
          final repo = SosRepository(Dio()..httpClientAdapter = adapter);
          final alert = await repo.trigger(rideId: 'r1', fix: _fix);
          expect(alert.id, 'abc123');
          expect(alert.isOpen, isTrue);
          expect(alert.status, 'OPEN');
          expect(adapter.requests.single.path, '/sos/trigger');
        });
      }
    }

    test('repository: a still-wrapped { ok, data } body is understood', () async {
      final repo = SosRepository(Dio()..httpClientAdapter = FakeSosAdapter(201, '{"ok":true,"data":{"id":"z9","status":"OPEN"}}'));
      expect((await repo.trigger(fix: _fix)).id, 'z9');
    });

    test('repository: a server error still throws', () async {
      final repo = SosRepository(Dio()..httpClientAdapter = FakeSosAdapter(500, '{"ok":false}'));
      expect(() => repo.trigger(fix: _fix), throwsA(isA<DioException>()));
    });

    for (final status in [200, 201]) {
      testWidgets('SOS sheet: HTTP $status shows the live pill and no error UI', (tester) async {
        final adapter = FakeSosAdapter(status, '{"id":"abc123","status":"open"}');
        await tester.pumpWidget(_host(launcher: FakeLauncher(), repo: SosRepository(Dio()..httpClientAdapter = adapter)));
        await _open(tester);
        await tester.tap(find.text('Send SOS Alert Now'));
        await tester.pump();
        // Real Dio pipeline: let its async chain finish.
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(find.text('SOS sent · Sharing live location with Prila Safety'), findsOneWidget);
        expect(find.byKey(const Key('sos-error')), findsNothing);
        expect(adapter.requests, hasLength(1));
        await tester.pumpWidget(const SizedBox()); // stops the ping timer
      });
    }
  });

  group('emergency contact', () {
    test('trigger body includes emergencyContact when saved, omits it when not', () async {
      final a1 = FakeSosAdapter(201, '{"id":"a","status":"OPEN"}');
      await SosRepository(Dio()..httpClientAdapter = a1).trigger(
        rideId: 'r1',
        fix: _fix,
        emergencyContactName: 'Lakshmi',
        emergencyContactPhone: '9876543210',
      );
      final body = a1.requests.single.data as Map;
      expect(body['emergencyContact'], {'name': 'Lakshmi', 'phone': '9876543210'});
      expect(body['rideId'], 'r1');
      expect(body['lat'], 17.4);
      expect(body['lng'], 78.4);

      final a2 = FakeSosAdapter(201, '{"id":"a","status":"OPEN"}');
      await SosRepository(Dio()..httpClientAdapter = a2).trigger(fix: _fix);
      expect((a2.requests.single.data as Map).containsKey('emergencyContact'), isFalse);

      // A contact with no name still sends the phone.
      final a3 = FakeSosAdapter(200, '{"id":"a","status":"OPEN"}');
      await SosRepository(Dio()..httpClientAdapter = a3).trigger(fix: _fix, emergencyContactPhone: '9876543210');
      expect((a3.requests.single.data as Map)['emergencyContact'], {'phone': '9876543210'});
    });

    testWidgets('sheet passes the saved contact into the trigger', (tester) async {
      final repo = FakeSosRepository();
      await tester.pumpWidget(_host(launcher: FakeLauncher(), repo: repo, profile: _contact));
      await _open(tester);
      await tester.tap(find.text('Send SOS Alert Now'));
      await tester.pump();
      await tester.pump();
      expect(repo.contacts.single, (name: 'Lakshmi', phone: '9876543210'));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no saved contact: no contact is sent and the contact share button is hidden', (tester) async {
      final repo = FakeSosRepository();
      await tester.pumpWidget(_host(launcher: FakeLauncher(), repo: repo));
      await _open(tester);
      expect(find.textContaining('Share live location with'), findsNothing);
      await tester.tap(find.text('Send SOS Alert Now'));
      await tester.pump();
      await tester.pump();
      expect(repo.contacts.single, (name: null, phone: null));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('contact share is >=48dp and opens SMS to the contact with the EMERGENCY text', (tester) async {
      final l = FakeLauncher();
      await tester.pumpWidget(_host(launcher: l, profile: _contact));
      await _open(tester);
      final label = find.text('Share live location with Lakshmi');
      expect(label, findsOneWidget);
      final box = find.ancestor(of: label, matching: find.byType(InkWell)).first;
      expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
      await tester.tap(label);
      await tester.pump();
      await tester.pump();
      final u = l.opened.single;
      expect(u.scheme, 'sms');
      expect(u.path, '+919876543210');
      expect(
        Uri.decodeComponent(u.toString().split('body=').last),
        'EMERGENCY: I need help on my Prila ride. Live location: https://maps.google.com/?q=17.400000,78.400000 | Pilot: Ravi Kumar (TS09AB1234)',
      );
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('contact share falls back to WhatsApp when SMS cannot open', (tester) async {
      final l = FakeLauncher()..refuse.add('sms');
      await tester.pumpWidget(_host(launcher: l, profile: _contact));
      await _open(tester);
      await tester.tap(find.text('Share live location with Lakshmi'));
      await tester.pump();
      await tester.pump();
      expect(l.opened.single.host, 'wa.me');
      expect(l.opened.single.path, '/919876543210');
      expect(l.opened.single.queryParameters['text'], contains('EMERGENCY'));
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 400));
    });

    testWidgets('Telugu label and a nameless contact', (tester) async {
      await tester.pumpWidget(_host(
        launcher: FakeLauncher(),
        profile: const RiderProfile(emergencyPhone: '9876543210'),
        locale: const Locale('te'),
      ));
      await _open(tester);
      final l10n = await AppLocalizations.delegate.load(const Locale('te'));
      expect(find.text(l10n.sosShareWithContact(l10n.sosContactDefaultName)), findsOneWidget);
      await tester.tap(find.text(l10n.cancel));
      await tester.pump(const Duration(milliseconds: 400));
    });
  });
}
