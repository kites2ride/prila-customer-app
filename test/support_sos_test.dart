import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/features/safety/data/sos_repository.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/features/support/presentation/login_help_sheet.dart';
import 'package:customer/l10n/app_localizations.dart';

import 'helpers/support_fakes.dart';

const _fix = SosFix(lat: 17.4, lng: 78.4, accuracyMeters: 12);

Widget _host(
  Widget Function(BuildContext) body, {
  required SupportConfig cfg,
  required FakeLauncher launcher,
  FakeLocator? locator,
  FakeSosRepository? repo,
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) => ProviderScope(
  key: UniqueKey(),
  overrides: [
    supportConfigProvider.overrideWith(() => FixedSupportConfig(cfg)),
    externalLauncherProvider.overrideWithValue(launcher),
    if (locator != null) sosLocatorProvider.overrideWithValue(locator),
    if (repo != null) sosRepositoryProvider.overrideWithValue(repo),
  ],
  child: MaterialApp(
    theme: theme ?? PrilaTheme.light(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(body: Builder(builder: body)),
  ),
);

Future<void> _openSos(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Widget _sosOpener(BuildContext c, {String? rideId = 'r1'}) => Center(
  child: TextButton(
    onPressed: () => showSosSheet(
      c,
      rideId: rideId,
      pilotName: 'Ravi Kumar',
      vehicleNumber: 'TS09AB1234',
    ),
    child: const Text('open'),
  ),
);

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('support config (Admin-managed, public, cached)', () {
    test('parses flat keys and defaults emergencyNumber to 112', () {
      final c = SupportConfig.fromJson({
        'supportPhone': '+919876543210',
        'supportWhatsapp': '919876543210',
      });
      expect(c.phone, '+919876543210');
      expect(c.whatsAppDigits, '919876543210');
      expect(c.emergencyNumber, '112');
      expect(c.phoneDisplay, '+91 98765 43210');
      expect(c.whatsAppDisplay, '+91 98765 43210');
      expect(SupportConfig.fromJson({'emergencyNumber': '100'}).emergencyNumber, '100');
      expect(const SupportConfig().hasPhone, isFalse);
      expect(const SupportConfig().hasWhatsApp, isFalse);
    });

    ProviderContainer container(Dio dio) {
      final c = ProviderContainer(overrides: [supportConfigDioProvider.overrideWithValue(dio)]);
      addTearDown(c.dispose);
      return c;
    }

    test('fetches without auth, then caches in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final adapter = FakeSupportAdapter(jsonEncode({
        'ok': true,
        'data': {'supportPhone': '+919000000001', 'supportWhatsapp': '919000000002', 'emergencyNumber': '112'},
      }));
      final c = container(Dio()..httpClientAdapter = adapter);
      await c.read(supportConfigProvider.notifier).refresh();
      expect(c.read(supportConfigProvider).phone, '+919000000001');
      expect(c.read(supportConfigProvider).whatsAppDigits, '919000000002');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SupportConfigStore.key), contains('+919000000001'));
    });

    test('offline with no cache: no numbers, emergency defaults to 112', () async {
      SharedPreferences.setMockInitialValues({});
      final c = container(Dio()..httpClientAdapter = FakeSupportAdapter(null));
      await c.read(supportConfigProvider.notifier).refresh();
      final cfg = c.read(supportConfigProvider);
      expect(cfg.hasPhone, isFalse);
      expect(cfg.hasWhatsApp, isFalse);
      expect(cfg.emergencyNumber, '112');
    });

    test('offline with a cache: cached Admin numbers are used', () async {
      SharedPreferences.setMockInitialValues({
        SupportConfigStore.key: jsonEncode({
          'supportPhone': '+919000000003',
          'supportWhatsapp': '',
          'emergencyNumber': '108',
        }),
      });
      final c = container(Dio()..httpClientAdapter = FakeSupportAdapter(null));
      c.read(supportConfigProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final cfg = c.read(supportConfigProvider);
      expect(cfg.phone, '+919000000003');
      expect(cfg.emergencyNumber, '108');
      expect(cfg.hasWhatsApp, isFalse);
    });
  });

  group('pre-login ? Help sheet', () {
    Widget sheet(SupportConfig cfg, FakeLauncher l) =>
        _host((_) => const LoginHelpSheet(), cfg: cfg, launcher: l);

    testWidgets('Admin numbers enable Call + WhatsApp, shown formatted, and dial / open wa.me', (tester) async {
      _tall(tester);
      final l = FakeLauncher();
      await tester.pumpWidget(sheet(
        const SupportConfig(phone: '+919876543210', whatsApp: '919876543211'),
        l,
      ));
      await tester.pump();
      expect(find.text('Call Support'), findsOneWidget);
      expect(find.text('WhatsApp Support'), findsOneWidget);
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(find.text('+91 98765 43211'), findsOneWidget);
      await tester.tap(find.text('Call Support'));
      await tester.pump();
      await tester.tap(find.text('WhatsApp Support'));
      await tester.pump();
      expect(l.opened.map((u) => u.toString()), ['tel:+919876543210', 'https://wa.me/919876543211']);
    });

    testWidgets('an unconfigured number hides its button (no dead disabled control)', (tester) async {
      _tall(tester);
      await tester.pumpWidget(sheet(const SupportConfig(phone: '+919876543210'), FakeLauncher()));
      await tester.pump();
      expect(find.text('Call Support'), findsOneWidget);
      expect(find.text('WhatsApp Support'), findsNothing);

      await tester.pumpWidget(sheet(const SupportConfig(whatsApp: '919876543211'), FakeLauncher()));
      await tester.pump();
      expect(find.text('Call Support'), findsNothing);
      expect(find.text('WhatsApp Support'), findsOneWidget);

      await tester.pumpWidget(sheet(const SupportConfig(), FakeLauncher()));
      await tester.pump();
      expect(find.text('Call Support'), findsNothing);
      expect(find.text('WhatsApp Support'), findsNothing);
      expect(find.text('Need help signing in?'), findsOneWidget);
    });
  });

  group('Emergency SOS sheet', () {
    const cfg = SupportConfig(phone: '+919876543210', emergencyNumber: '112');

    testWidgets('Send now captures lat/lng, POSTs the trigger, shows the live pill, dials 112, shares the text', (tester) async {
      _tall(tester);
      final l = FakeLauncher();
      final repo = FakeSosRepository();
      final loc = FakeLocator(const SosLocationResult.ok(_fix));
      await tester.pumpWidget(_host(_sosOpener, cfg: cfg, launcher: l, locator: loc, repo: repo));
      await _openSos(tester);

      expect(find.text('Emergency SOS'), findsOneWidget);
      expect(find.text('Send SOS Alert Now'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.byKey(const Key('sos-countdown')), findsOneWidget);

      await tester.tap(find.text('Send SOS Alert Now'));
      await tester.pump();
      await tester.pump();
      expect(repo.triggers, hasLength(1));
      expect(repo.triggers.single.rideId, 'r1');
      expect(repo.triggers.single.fix.lat, 17.4);
      expect(repo.triggers.single.fix.lng, 78.4);
      expect(repo.triggers.single.fix.accuracyMeters, 12);
      expect(find.text('SOS sent · Sharing live location with Prila Safety'), findsOneWidget);
      expect(find.text('17.40000, 78.40000'), findsOneWidget);

      await tester.tap(find.text('Call Emergency (112)'));
      await tester.pump();
      expect(l.opened.last.toString(), 'tel:112');
      await tester.tap(find.text('Call Prila Safety Support'));
      await tester.pump();
      expect(l.opened.last.toString(), 'tel:+919876543210');

      await tester.tap(find.text('Share Live Location (WhatsApp / SMS)'));
      await tester.pump();
      final url = l.opened.last;
      expect(url.host, 'wa.me');
      expect(
        url.queryParameters['text'],
        'EMERGENCY: I need help on my Prila ride. Live location: https://maps.google.com/?q=17.400000,78.400000 | Pilot: Ravi Kumar (TS09AB1234)',
      );

      await tester.pumpWidget(const SizedBox()); // disposes the ping timer
    });

    testWidgets('auto-sends after the 3-second countdown, then pings every 15 s', (tester) async {
      _tall(tester);
      final repo = FakeSosRepository();
      final loc = FakeLocator(const SosLocationResult.ok(_fix));
      await tester.pumpWidget(_host(_sosOpener, cfg: cfg, launcher: FakeLauncher(), locator: loc, repo: repo));
      await _openSos(tester);
      expect(repo.triggers, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(repo.triggers, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(repo.triggers, hasLength(1));

      await tester.pump(const Duration(seconds: 15));
      await tester.pump();
      expect(repo.updates, hasLength(1));
      expect(repo.updates.single.id, 'sos1');
      await tester.pump(const Duration(seconds: 15));
      await tester.pump();
      expect(repo.updates, hasLength(2));

      // Pings continue even after the sheet is closed (SOS mode outlives the sheet).
      await tester.tap(find.text('Close'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 15));
      await tester.pump();
      expect(repo.updates, hasLength(3));

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('Cancel before the countdown ends sends nothing', (tester) async {
      _tall(tester);
      final repo = FakeSosRepository();
      await tester.pumpWidget(_host(_sosOpener, cfg: cfg, launcher: FakeLauncher(), locator: FakeLocator(const SosLocationResult.ok(_fix)), repo: repo));
      await _openSos(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 5));
      expect(repo.triggers, isEmpty);
      expect(find.text('Emergency SOS'), findsNothing);
    });

    testWidgets('location denied: clear message, nothing sent, 112 call still works', (tester) async {
      _tall(tester);
      final l = FakeLauncher();
      final repo = FakeSosRepository();
      final loc = FakeLocator(const SosLocationResult.failed(SosLocationIssue.denied));
      await tester.pumpWidget(_host(_sosOpener, cfg: cfg, launcher: l, locator: loc, repo: repo));
      await _openSos(tester);
      await tester.tap(find.text('Send SOS Alert Now'));
      await tester.pump();
      await tester.pump();
      expect(repo.triggers, isEmpty);
      expect(find.byKey(const Key('sos-error')), findsOneWidget);
      expect(find.textContaining('Location permission is needed'), findsOneWidget);
      expect(find.text('Send SOS Alert Now'), findsOneWidget); // retry
      await tester.tap(find.text('Call Emergency (112)'));
      await tester.pump();
      expect(l.opened.single.toString(), 'tel:112');
    });

    testWidgets('server failure is explained and retryable; safety call hidden when not configured', (tester) async {
      _tall(tester);
      final repo = FakeSosRepository()..triggerError = DioException(requestOptions: RequestOptions());
      await tester.pumpWidget(_host(_sosOpener, cfg: const SupportConfig(), launcher: FakeLauncher(), locator: FakeLocator(const SosLocationResult.ok(_fix)), repo: repo));
      await _openSos(tester);
      await tester.tap(find.text('Send SOS Alert Now'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining("Couldn't send the SOS alert"), findsOneWidget);
      expect(find.text('Call Prila Safety Support'), findsNothing);
      expect(find.text('Call Emergency (112)'), findsOneWidget);
    });

    testWidgets('Share falls back to SMS when WhatsApp cannot open', (tester) async {
      _tall(tester);
      final l = FakeLauncher()..refuse.add('wa.me');
      await tester.pumpWidget(_host((c) => _sosOpener(c, rideId: null), cfg: cfg, launcher: l, locator: FakeLocator(const SosLocationResult.ok(_fix)), repo: FakeSosRepository()));
      await _openSos(tester);
      await tester.tap(find.text('Share Live Location (WhatsApp / SMS)'));
      await tester.pump();
      await tester.pump();
      expect(l.opened.single.scheme, 'sms');
      expect(l.opened.single.toString(), contains('EMERGENCY'));
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 400));
    });

    test('share text omits the pilot part when unknown', () async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(
        sosShareText(l10n, lat: 1, lng: 2),
        'EMERGENCY: I need help on my Prila ride. Live location: https://maps.google.com/?q=1.000000,2.000000',
      );
    });

    testWidgets('action buttons are >= 48dp in the SOS sheet', (tester) async {
      _tall(tester);
      await tester.pumpWidget(_host(_sosOpener, cfg: cfg, launcher: FakeLauncher(), locator: FakeLocator(const SosLocationResult.ok(_fix)), repo: FakeSosRepository()));
      await _openSos(tester);
      for (final t in ['Send SOS Alert Now', 'Call Emergency (112)', 'Call Prila Safety Support', 'Share Live Location (WhatsApp / SMS)', 'Cancel']) {
        final box = find.ancestor(of: find.text(t), matching: find.byType(InkWell)).evaluate().isEmpty
            ? find.ancestor(of: find.text(t), matching: find.byType(TextButton))
            : find.ancestor(of: find.text(t), matching: find.byType(InkWell));
        expect(tester.getSize(box.first).height, greaterThanOrEqualTo(48), reason: t);
      }
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 400));
    });
  });
}
