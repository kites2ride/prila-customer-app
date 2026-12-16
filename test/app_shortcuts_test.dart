import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/settings/application/shortcut_launcher.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';
import 'package:customer/features/settings/data/pin_shortcut_service.dart';
import 'package:customer/features/settings/presentation/app_shortcuts_page.dart';
import 'package:customer/features/settings/presentation/shortcut_host.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

const _home = PlacePoint(name: 'Home', address: '12 Rose Street, Karimnagar', lat: 18.4386, lng: 79.1288);
const _cafe = PlacePoint(name: 'Green Cafe', address: 'MG Road, Karimnagar', lat: 18.45, lng: 79.14);

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(BootstrapConfig.fromJson({
      'city': {
        'services': [
          {'type': 'bike', 'name': 'Bike Ride', 'order': 1},
        ],
      },
    }));
  }
}

class _FakeQuickActions implements QuickActionsClient {
  void Function(String type)? onAction;
  List<({String type, String title})> items = [];
  @override
  void initialize(void Function(String type) onAction) => this.onAction = onAction;
  @override
  Future<void> setItems(List<({String type, String title})> items) async => this.items = items;
}

MyPlaces _places({bool withHome = true}) => MyPlaces(
  saved: [if (withHome) const SavedPlace(label: SavedLabel.home, place: _home)],
  recents: const [_cafe],
);

List<Override> _overrides(MyPlaces places, {_FakeQuickActions? qa, PinShortcutService? pin}) => [
  myPlacesProvider.overrideWith((ref) async => places),
  riderPhoneProvider.overrideWith((ref) async => null),
  bootstrapProvider.overrideWith((ref) => _Bootstrap(ref)),
  if (qa != null) quickActionsClientProvider.overrideWithValue(qa),
  if (pin != null) pinShortcutServiceProvider.overrideWithValue(pin),
];

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  required List<Override> overrides,
  Locale locale = const Locale('en'),
  bool dark = false,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => home),
    GoRoute(path: '/settings/shortcuts', builder: (_, __) => const AppShortcutsPage()),
    GoRoute(
      path: '/saved-places',
      builder: (c, __) => Scaffold(body: Column(children: [const Text('saved places editor'), TextButton(onPressed: () => c.pop(), child: const Text('go back'))])),
    ),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
      theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  ));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('Settings -> App shortcuts opens the page', (tester) async {
    await _pump(tester, const SettingsPage(), overrides: _overrides(_places()));
    expect(find.text('App shortcuts'), findsOneWidget);
    expect(find.text('Create shortcuts on home launcher'), findsOneWidget);
    await tester.tap(find.text('App shortcuts'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Book a Ride'), findsNothing);
  });

  testWidgets('no favourites: empty state with Add Favourite, no generic rows', (tester) async {
    await _pump(tester, const AppShortcutsPage(), overrides: _overrides(_places(withHome: false)));
    expect(find.text('No favourites added yet'), findsOneWidget);
    expect(find.text('Add a favourite place first to create a 1-tap shortcut on your home screen.'), findsOneWidget);
    expect(find.text('Add Favourite'), findsOneWidget);
    expect(find.text('Book a Ride'), findsNothing);
    expect(find.text('Set Home'), findsNothing);
    expect(find.text('Pin'), findsNothing);
    final icon = tester.getSize(find.byKey(const ValueKey('shortcut-empty-icon')));
    expect((icon.width, icon.height), (56, 56));
    final btn = tester.getSize(find.ancestor(of: find.text('Add Favourite'), matching: find.byType(InkWell)).first);
    expect(btn.height, greaterThanOrEqualTo(48));
  });

  testWidgets('Add Favourite opens saved places; returning refreshes and lists the new favourite', (tester) async {
    var places = _places(withHome: false);
    var loads = 0;
    await _pump(tester, const AppShortcutsPage(), overrides: [
      ..._overrides(places),
      myPlacesProvider.overrideWith((ref) async {
        loads++;
        return places;
      }),
    ]);
    expect(loads, 1);
    await tester.tap(find.text('Add Favourite'));
    await tester.pumpAndSettle();
    expect(find.text('saved places editor'), findsOneWidget);
    places = _places(); // the rider saved Home in the editor
    await tester.tap(find.text('go back'));
    await tester.pumpAndSettle();
    expect(loads, 2);
    expect(find.text('No favourites added yet'), findsNothing);
    expect(find.text('12 Rose Street, Karimnagar'), findsOneWidget);
    expect(find.text('Pin'), findsOneWidget);
  });

  testWidgets('favourites listed with address and 48dp Pin buttons; recents and quick actions are not', (tester) async {
    await _pump(tester, const AppShortcutsPage(), overrides: _overrides(_places()));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('12 Rose Street, Karimnagar'), findsOneWidget);
    expect(find.text('Book a Ride'), findsNothing);
    expect(find.text('Green Cafe'), findsNothing);
    expect(find.text('Set Work'), findsNothing);
    expect(find.text('Pin'), findsOneWidget);
    expect(find.byIcon(LucideIcons.pin), findsOneWidget);
    expect(find.text('+ Add Another Favourite'), findsOneWidget);
    final box = tester.getSize(find.ancestor(of: find.text('Pin'), matching: find.byType(InkWell)).first);
    expect(box.height, greaterThanOrEqualTo(48));
    final add = tester.getSize(find.ancestor(of: find.text('+ Add Another Favourite'), matching: find.byType(InkWell)).first);
    expect(add.height, greaterThanOrEqualTo(48));
  });

  testWidgets('Home and Work both saved: Pin for each, no Add Another button', (tester) async {
    const work = PlacePoint(name: 'Office', address: 'Tech Park', lat: 18.5, lng: 79.2);
    await _pump(tester, const AppShortcutsPage(), overrides: _overrides(const MyPlaces(saved: [
      SavedPlace(label: SavedLabel.home, place: _home),
      SavedPlace(label: SavedLabel.work, place: work),
    ])));
    expect(find.text('Pin'), findsNWidgets(2));
    expect(find.text('+ Add Another Favourite'), findsNothing);
  });

  testWidgets('renders in Telugu and dark', (tester) async {
    await _pump(tester, const AppShortcutsPage(),
        overrides: _overrides(_places()), locale: const Locale('te'), dark: true);
    expect(find.text('ఇంటికి రైడ్'), findsNothing);
    expect(find.text('పిన్'), findsOneWidget);
    expect(find.text('+ మరో ఇష్టమైన స్థలాన్ని జోడించండి'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pin calls the channel with id, labels and routeUri', (tester) async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('test/shortcuts');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return true;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final pin = PinShortcutService(channel: channel, isAndroid: () => true);
    await _pump(tester, const AppShortcutsPage(), overrides: _overrides(_places(), pin: pin));
    await tester.tap(find.text('Pin'));
    await tester.pump();
    expect(calls.single.method, 'pinShortcut');
    final args = calls.single.arguments as Map;
    expect(args['id'], 'prila_home');
    expect(args['shortLabel'], 'Ride to Home');
    expect(args['longLabel'], 'Ride to Home');
    expect(args['routeUri'], 'prila://book?type=home');
    expect(find.textContaining('Confirm it on your home screen'), findsOneWidget);
  });

  test('syncFavourites sends managed ids and current labels (Android only)', () async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('test/shortcuts3');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (c) async {
      calls.add(c);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await PinShortcutService(channel: channel, isAndroid: () => false).syncFavourites([]);
    expect(calls, isEmpty);
    await PinShortcutService(channel: channel, isAndroid: () => true).syncFavourites([
      (id: 'prila_home', label: 'Ride to Home', routeUri: ShortcutTarget.home.toUri()),
    ]);
    final args = calls.single.arguments as Map;
    expect(calls.single.method, 'syncShortcuts');
    expect(args['managedIds'], ['prila_home', 'prila_work']);
    expect((args['active'] as List).single, {'id': 'prila_home', 'label': 'Ride to Home', 'routeUri': 'prila://book?type=home'});
  });

  testWidgets('unsupported launcher / non-Android shows the long-press fallback', (tester) async {
    final pin = PinShortcutService(isAndroid: () => false);
    await _pump(tester, const AppShortcutsPage(), overrides: _overrides(_places(), pin: pin));
    await tester.tap(find.text('Pin').first);
    await tester.pump();
    expect(find.textContaining("can't pin shortcuts"), findsOneWidget);
    expect(find.textContaining('Long-press the Prila app icon'), findsOneWidget);
  });

  test('channel error maps to error result, false maps to unsupported', () async {
    const channel = MethodChannel('test/shortcuts2');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final svc = PinShortcutService(channel: channel, isAndroid: () => true);
    final uri = Uri.parse('prila://book');
    messenger.setMockMethodCallHandler(channel, (_) async => false);
    expect(await svc.pin(id: 'a', shortLabel: 'a', longLabel: 'a', routeUri: uri), PinShortcutResult.unsupported);
    messenger.setMockMethodCallHandler(channel, (_) async => throw PlatformException(code: 'pin_failed'));
    expect(await svc.pin(id: 'a', shortLabel: 'a', longLabel: 'a', routeUri: uri), PinShortcutResult.error);
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('ShortcutTarget URIs round-trip', () {
    for (final t in [ShortcutTarget.book, ShortcutTarget.home, ShortcutTarget.work, ShortcutTarget.rides, ShortcutTarget.place(_cafe)]) {
      final back = ShortcutTarget.fromUri(t.toUri())!;
      expect(back.kind, t.kind);
    }
    final p = ShortcutTarget.fromUri(ShortcutTarget.place(_cafe).toUri())!.place!;
    expect(p.sameSpot(_cafe), isTrue);
    expect(p.name, 'Green Cafe');
    expect(ShortcutTarget.fromUri(Uri.parse('https://example.com/book')), isNull);
  });

  group('launcher', () {
    ProviderContainer container(MyPlaces places) {
      final c = ProviderContainer(overrides: _overrides(places));
      addTearDown(c.dispose);
      c.read(bootstrapProvider.notifier).refresh();
      return c;
    }

    test('home deep link resolves to a pre-filled drop', () async {
      final c = container(_places());
      final plan = await c.read(shortcutLauncherProvider).resolve(ShortcutTarget.fromUri(Uri.parse('prila://book?type=home'))!);
      expect(plan.route, '/book');
      expect(plan.placeMissing, isFalse);
      final draft = c.read(bookingDraftProvider);
      expect(draft.drop?.name, 'Home');
      expect(draft.serviceType, 'bike');
    });

    test('place shortcut resolves; missing home falls back to empty search', () async {
      final c = container(_places(withHome: false));
      var plan = await c.read(shortcutLauncherProvider).resolve(ShortcutTarget.place(_cafe));
      expect(c.read(bookingDraftProvider).drop?.name, 'Green Cafe');
      expect(plan.placeMissing, isFalse);
      plan = await c.read(shortcutLauncherProvider).resolve(ShortcutTarget.home);
      expect(plan.route, '/book');
      expect(plan.placeMissing, isTrue);
      expect(c.read(bookingDraftProvider).drop, isNull);
    });

    test('rides opens the rides tab; unauthenticated target waits in memory then resumes', () async {
      final c = container(_places());
      expect((await c.read(shortcutLauncherProvider).resolve(ShortcutTarget.rides)).openRidesTab, isTrue);
      // Signed out: the link only parks the target (nothing is booked).
      c.read(pendingShortcutProvider.notifier).state = ShortcutTarget.work;
      expect(c.read(bookingDraftProvider).drop, isNull);
      // After OTP login Home takes the pending target and resolves it.
      final pending = c.read(pendingShortcutProvider)!;
      c.read(pendingShortcutProvider.notifier).state = null;
      final plan = await c.read(shortcutLauncherProvider).resolve(pending);
      expect(plan.placeMissing, isTrue); // no Work saved in this fixture
      expect(c.read(pendingShortcutProvider), isNull);
    });
  });

  testWidgets('quick actions are registered (localized) and a tap becomes a pending target', (tester) async {
    final qa = _FakeQuickActions();
    final container = ProviderContainer(overrides: _overrides(_places(), qa: qa));
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const Directionality(textDirection: TextDirection.ltr, child: ShortcutHost(child: SizedBox())),
    ));
    await tester.pump();
    expect(qa.items.map((i) => i.title), ['Book a Ride', 'Ride to Home', 'Ride to Work', 'Your Rides']);
    qa.onAction!('ride_work');
    expect(container.read(pendingShortcutProvider)?.kind, ShortcutKind.work);
  });
}
