// ignore_for_file: depend_on_referenced_packages
import 'dart:io';
import 'dart:ui' show SemanticsAction;

import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/slide_to_confirm.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/features/safety/application/sos_session.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/features/safety/data/sos_repository.dart';
import 'package:customer/features/safety/presentation/sos_slide_gate.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'helpers/support_fakes.dart';

const _fix = SosFix(lat: 17.4, lng: 78.4, accuracyMeters: 12);

/// Everything an SOS could touch, faked and counted. [adapter] sees every SOS HTTP request the app makes.
class _Rig {
  _Rig({int status = 201})
    : adapter = FakeSosAdapter(status, '{"id":"sos1","status":"OPEN"}');
  final FakeSosAdapter adapter;
  final locator = FakeLocator(const SosLocationResult.ok(_fix));
  final launcher = FakeLauncher();

  List<Override> get overrides => [
    supportConfigProvider.overrideWith(() => FixedSupportConfig(const SupportConfig(phone: '+919876543210'))),
    externalLauncherProvider.overrideWithValue(launcher),
    sosLocatorProvider.overrideWithValue(locator),
    sosRepositoryProvider.overrideWithValue(SosRepository(Dio()..httpClientAdapter = adapter)),
    secureStoreProvider.overrideWithValue(MemSecureStore()),
  ];

  void expectNothingSent() {
    expect(adapter.requests, isEmpty, reason: 'no SOS request');
    expect(locator.calls, 0, reason: 'no location read');
    expect(launcher.opened, isEmpty, reason: 'no call or message opened');
  }
}

Widget _host(
  _Rig rig, {
  String? rideId = 'r1',
  Locale locale = const Locale('en'),
  bool dark = false,
  bool reducedMotion = false,
  double textScale = 1,
  EdgeInsets gestureInsets = EdgeInsets.zero,
}) => ProviderScope(
  overrides: rig.overrides,
  child: MaterialApp(
    theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reducedMotion,
        textScaler: TextScaler.linear(textScale),
        systemGestureInsets: gestureInsets,
      ),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: Consumer(
          builder: (context, ref, _) => SosButton(
            onPressed: () => openSos(
              context,
              ref,
              rideId: rideId,
              pilotName: 'Ravi Kumar',
              vehicleNumber: 'TS09AB1234',
            ),
          ),
        ),
      ),
    ),
  ),
);

void _size(WidgetTester tester, [Size size = const Size(400, 1000)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

final _gate = find.byType(SosSlideGate);
final _sheet = find.byType(SosSheet);
final _slider = find.byType(SlideToConfirm);
final _thumb = find.descendant(of: _slider, matching: find.byIcon(LucideIcons.chevronsRight));

Future<void> _tapSos(WidgetTester tester) async {
  await tester.tap(find.byType(SosButton));
  await tester.pumpAndSettle();
}

/// Drags the thumb until it has covered [share] of its travel, with the finger still down.
Future<TestGesture> _slideTo(WidgetTester tester, double share, {double slant = 0}) async {
  final start = tester.getCenter(_thumb);
  final travel = tester.getSize(_slider).width - 56; // thumb (48) + its 4dp inset on both sides
  final g = await tester.startGesture(start);
  await g.moveBy(Offset(20, slant)); // past the touch slop
  await tester.pump();
  final done = tester.getCenter(_thumb).dx - start.dx;
  await g.moveBy(Offset(travel * share - done, slant));
  await tester.pump();
  expect((tester.getCenter(_thumb).dx - start.dx) / travel, moreOrLessEquals(share, epsilon: 0.005));
  return g;
}

/// Stops the ping / countdown timers of an open SOS.
Future<void> _dispose(WidgetTester tester) => tester.pumpWidget(const SizedBox());

void main() {
  group('the gate', () {
    testWidgets('tapping SOS opens the slide gate, not the SOS sheet, and nothing is sent however long it stays open', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      await _tapSos(tester);

      expect(_gate, findsOneWidget);
      expect(_sheet, findsNothing);
      expect(find.text('Need emergency help?'), findsOneWidget);
      expect(find.text('Slide, and the SOS alert goes out in 3 seconds. You can cancel before then.'), findsOneWidget);
      expect(find.text('Just checking? Close this. Nothing has been sent.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      rig.expectNothingSent();
    });

    testWidgets('a partial slide (79%) snaps back and opens nothing', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      await _tapSos(tester);
      final start = tester.getCenter(_thumb);
      final g = await _slideTo(tester, 0.79);
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getCenter(_thumb).dx, greaterThan(start.dx), reason: 'eases back, does not jump');
      await tester.pumpAndSettle();
      expect(tester.getCenter(_thumb), start);
      expect(_gate, findsOneWidget);
      expect(_sheet, findsNothing);
      rig.expectNothingSent();
    });

    testWidgets('a full slide (81%) swaps straight to the unchanged SOS sheet, which alerts only after its own countdown', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      await _tapSos(tester);
      final g = await _slideTo(tester, 0.81);
      expect(_sheet, findsNothing, reason: 'only letting go confirms');
      await g.up();
      await tester.pump(); // the very next frame already has the SOS sheet: no empty gap between the two
      expect(_sheet, findsOneWidget);
      final sheet = tester.widget<SosSheet>(_sheet);
      expect((sheet.rideId, sheet.pilotName, sheet.vehicleNumber), ('r1', 'Ravi Kumar', 'TS09AB1234'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(_gate, findsNothing);
      rig.expectNothingSent();

      await tester.pump(const Duration(seconds: 3));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20)); // real Dio pipeline
      }
      expect(rig.adapter.requests.map((r) => r.path), ['/sos/trigger']);
      await _dispose(tester);
    });

    testWidgets('sliding back below the mark before letting go does not confirm', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      await _tapSos(tester);
      final g = await _slideTo(tester, 0.95);
      await g.moveBy(const Offset(-150, 0));
      await g.up();
      await tester.pumpAndSettle();
      expect(_gate, findsOneWidget);
      expect(_sheet, findsNothing);
      rig.expectNothingSent();
    });

    testWidgets('a slanted slide still works and cannot drag the sheet away', (tester) async {
      _size(tester);
      await tester.pumpWidget(_host(_Rig()));
      await _tapSos(tester);
      await tester.drag(_thumb, const Offset(30, 300));
      await tester.pumpAndSettle();
      expect(_gate, findsOneWidget);
      final g = await _slideTo(tester, 0.9, slant: 15);
      await g.up();
      await tester.pump();
      expect(_sheet, findsOneWidget);
      await _dispose(tester);
    });

    testWidgets('ticks at the mark and gives a medium haptic on completion', (tester) async {
      _size(tester);
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'HapticFeedback.vibrate') haptics.add(c.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await tester.pumpWidget(_host(_Rig()));
      await _tapSos(tester);
      haptics.clear();
      final g = await _slideTo(tester, 0.7);
      expect(haptics, isEmpty);
      await g.moveBy(const Offset(60, 0));
      expect(haptics, ['HapticFeedbackType.selectionClick']);
      await g.up();
      expect(haptics, ['HapticFeedbackType.selectionClick', 'HapticFeedbackType.mediumImpact']);
      await _dispose(tester);
    });

    testWidgets('Cancel, back and tapping outside all close it with nothing sent', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      for (final close in [
        () => tester.tap(find.text('Cancel')),
        () async => tester.binding.handlePopRoute(),
        () => tester.tapAt(const Offset(200, 20)),
      ]) {
        await _tapSos(tester);
        expect(_gate, findsOneWidget);
        await close();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 10));
        expect(_gate, findsNothing);
        expect(_sheet, findsNothing);
        expect(find.byType(SosButton), findsOneWidget, reason: 'the page underneath stays');
      }
      rig.expectNothingSent();
    });
  });

  group('works without a network', () {
    testWidgets('offline: the slide opens SOS and 112 can be called even though the alert cannot be sent', (tester) async {
      _size(tester, const Size(400, 1400));
      final rig = _Rig(status: 500);
      await tester.pumpWidget(_host(rig));
      await _tapSos(tester);
      await (await _slideTo(tester, 1)).up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Call Emergency (112)'));
      await tester.pump();
      expect(rig.launcher.opened.single.toString(), 'tel:112');
      await _dispose(tester);
    });
  });

  group('an SOS that is already live', () {
    Future<void> goLive(WidgetTester tester, String rideId) => ProviderScope.containerOf(tester.element(find.byType(SosButton)))
        .read(sosSessionProvider.notifier)
        .trigger(rideId: rideId, fix: _fix);

    testWidgets('for this ride: skips the slide and shows the live SOS at once', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      await tester.runAsync(() => goLive(tester, 'r1'));
      expect(rig.adapter.requests, hasLength(1));

      await tester.tap(find.byType(SosButton));
      await tester.pump();
      expect(_gate, findsNothing);
      expect(_sheet, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('sos-sent-pill')), findsOneWidget);
      expect(rig.adapter.requests, hasLength(1), reason: 'reopening does not alert again');
      await _dispose(tester);
    });

    testWidgets('for another ride: the slide is still asked for', (tester) async {
      _size(tester);
      await tester.pumpWidget(_host(_Rig()));
      await tester.runAsync(() => goLive(tester, 'old-ride'));
      await tester.tap(find.byType(SosButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_gate, findsOneWidget);
      expect(_sheet, findsNothing);
      await _dispose(tester);
    });
  });

  group('without sliding', () {
    testWidgets('the tap link needs a second, separate tap; a double tap on it starts nothing', (tester) async {
      _size(tester);
      final rig = _Rig();
      await tester.pumpWidget(_host(rig));
      await _tapSos(tester);
      final link = tester.getCenter(find.text("Can't slide? Tap here"));
      await tester.tapAt(link);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(link);
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
      expect(_gate, findsOneWidget);
      expect(_slider, findsNothing);
      rig.expectNothingSent();

      await tester.tap(find.text('Yes, start SOS'));
      await tester.pump();
      expect(_sheet, findsOneWidget);
      await _dispose(tester);
    });

    testWidgets('screen reader: the slider is a labelled button whose action opens SOS', (tester) async {
      _size(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(_Rig()));
      await _tapSos(tester);
      final node = tester.getSemantics(find.bySemanticsLabel('Slide to start SOS'));
      expect(
        node,
        matchesSemantics(
          label: 'Slide to start SOS',
          hint: 'Starts the SOS alert. You can cancel before it is sent.',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(_sheet, findsOneWidget);
      handle.dispose();
      await _dispose(tester);
    });
  });

  group('looks', () {
    for (final dark in [false, true]) {
      for (final lang in ['en', 'te']) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('${dark ? 'dark' : 'light'} / $lang / text x$scale: flat, 1dp border, >=48dp, no overflow', (tester) async {
            _size(tester, const Size(320, 640));
            await tester.pumpWidget(_host(_Rig(), locale: Locale(lang), dark: dark, textScale: scale));
            await _tapSos(tester);
            final l10n = await AppLocalizations.delegate.load(Locale(lang));
            final c = dark ? PrilaColors.dark : PrilaColors.light;

            for (final t in [l10n.sosGateTitle, l10n.sosGateHelper(3), l10n.sosGateNothingSent, l10n.sosGateSlide, l10n.sosGateTapInstead, l10n.cancel]) {
              expect(find.text(t), findsOneWidget, reason: t);
            }
            final sheetShape = tester.widget<BottomSheet>(find.byType(BottomSheet)).shape! as RoundedRectangleBorder;
            expect((sheetShape.side.width, sheetShape.side.color), (1.0, c.borderDefault));
            final track = tester.widget<Container>(find.descendant(of: _slider, matching: find.byType(Container)).first).decoration! as BoxDecoration;
            expect((track.border! as Border).top.width, 1.0);
            for (final e in find.descendant(of: _gate, matching: find.byType(DecoratedBox)).evaluate()) {
              final d = (e.widget as DecoratedBox).decoration;
              if (d is BoxDecoration) expect((d.gradient, d.boxShadow), (null, null));
            }
            expect(tester.getSize(_slider).height, greaterThanOrEqualTo(48));
            for (final b in find.descendant(of: _gate, matching: find.byType(TextButton)).evaluate()) {
              expect(b.size!.height, greaterThanOrEqualTo(48));
            }
            // The whole slider label is visible, between the thumb and the end of the track.
            final label = tester.getRect(find.text(l10n.sosGateSlide));
            expect(label.left, greaterThanOrEqualTo(tester.getTopLeft(_slider).dx + 52), reason: 'not under the thumb');
            expect(label.right, lessThanOrEqualTo(tester.getTopRight(_slider).dx));
            expect(tester.renderObject<RenderParagraph>(find.text(l10n.sosGateSlide)).didExceedMaxLines, isFalse);

            await tester.ensureVisible(find.text(l10n.sosGateTapInstead));
            await tester.tap(find.text(l10n.sosGateTapInstead));
            await tester.pumpAndSettle();
            expect(find.text(l10n.sosGateTapConfirm), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    testWidgets('reduced motion: the thumb snaps back in one frame and the sheets switch with no animation', (tester) async {
      _size(tester);
      await tester.pumpWidget(_host(_Rig(), reducedMotion: true));
      await tester.tap(find.byType(SosButton));
      await tester.pump();
      expect(_gate.hitTestable(), findsOneWidget, reason: 'the gate itself opens without an animation');
      await tester.pump(const Duration(seconds: 1)); // the SOS button's own tap ripple ends
      final start = tester.getCenter(_thumb);
      await (await _slideTo(tester, 0.5)).up();
      await tester.pump();
      expect(tester.getCenter(_thumb), start);
      expect(tester.hasRunningAnimations, isFalse);

      await (await _slideTo(tester, 0.9)).up();
      await tester.pump();
      await tester.pump();
      expect(_gate, findsNothing);
      expect(_sheet, findsOneWidget);
      await _dispose(tester);
    });

    testWidgets('the thumb starts clear of the Android back-swipe edge', (tester) async {
      _size(tester);
      await tester.pumpWidget(_host(_Rig(), gestureInsets: const EdgeInsets.symmetric(horizontal: 40)));
      await _tapSos(tester);
      expect(tester.getTopLeft(_slider).dx, greaterThan(40));
    });
  });

  group('the real entry points', () {
    setUpAll(() => GoogleMapsFlutterPlatform.instance = _FakeMaps());

    testWidgets('live ride page: SOS asks for the slide, then opens for this ride and pilot', (tester) async {
      _size(tester, const Size(800, 1800));
      final rig = _Rig();
      final router = GoRouter(
        initialLocation: '/ride/r1',
        routes: [GoRoute(path: '/ride/:id', builder: (_, s) => RideTrackingPage(rideId: s.pathParameters['id']!))],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...rig.overrides,
            bootstrapProvider.overrideWith((ref) => _Bootstrap(ref)),
            rideRepositoryProvider.overrideWithValue(_Rides()),
          ],
          child: MaterialApp.router(
            theme: PrilaTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byType(SosButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_gate, findsOneWidget);
      expect(_sheet, findsNothing);
      rig.expectNothingSent();

      await (await _slideTo(tester, 0.9)).up();
      await tester.pump();
      final sheet = tester.widget<SosSheet>(_sheet);
      expect((sheet.rideId, sheet.pilotName, sheet.vehicleNumber), ('r1', 'Ravi Kumar', 'TS09AB1234'));
      await _dispose(tester);
    });

    testWidgets('Account tab: Safety & SOS asks for the slide', (tester) async {
      _size(tester, const Size(800, 6000));
      final rig = _Rig();
      await tester.pumpWidget(
        ProviderScope(
          overrides: rig.overrides,
          child: MaterialApp(
            theme: PrilaTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: AccountTab(onSelectTab: (_) {})),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Safety & SOS'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_gate, findsOneWidget);
      expect(_sheet, findsNothing);
      await tester.pump(const Duration(seconds: 5));
      rig.expectNothingSent();
      await _dispose(tester);
    });

    test('no other screen opens the SOS sheet directly', () {
      final direct = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && f.readAsStringSync().contains(RegExp(r'\b(showSosSheet|SosSheet)\(')))
          .map((f) => f.path.replaceAll(r'\', '/'))
          .toSet();
      expect(direct, {'lib/features/safety/sos_flow.dart', 'lib/features/safety/presentation/sos_slide_gate.dart'});
    });
  });
}

class _Rides implements RideRepository {
  @override
  Future<Map<String, dynamic>> get(String id) async => {
    'id': 'r1',
    'status': 'pilot_arriving',
    'updatedAt': '2026-01-01T10:00:00Z',
    'serviceType': 'bike',
    'pickup': {'name': 'Ameerpet'},
    'drop': {'name': 'Madhapur'},
    'pilot': {'name': 'Ravi Kumar', 'vehicleType': 'bike', 'vehicleNumber': 'TS09AB1234'},
  };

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
