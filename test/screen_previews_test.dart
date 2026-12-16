// Visual preview generator: renders every major screen at 390x844 in
//   light/en, dark/en, light/te and dark/te
// and writes full-screen PNGs to test/screen_previews/ (git-ignored) so a human (or an agent with an image
// viewer) can inspect layout, spacing, contrast and Telugu wrapping.
//
//   flutter test --update-goldens test/screen_previews_test.dart
//
// The PNGs are git-ignored, so the test only runs when goldens are being (re)generated; in a plain
// `flutter test` it is skipped instead of failing on missing files.
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/booking/presentation/confirm_ride_page.dart';
import 'package:customer/features/booking/presentation/coupon_sheet.dart';
import 'package:customer/features/booking/presentation/search_place_page.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/presentation/ride_complete_view.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/features/rides/presentation/trip_details_page.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/coupons_page.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/features/profile/presentation/profile_page.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/features/auth/presentation/otp_page.dart';
import 'package:customer/features/gates/presentation/maintenance_page.dart';
import 'package:customer/features/gates/presentation/update_page.dart';
import 'package:customer/features/onboarding/presentation/permissions_page.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/account/presentation/saved_places_page.dart';
import 'package:customer/features/home/presentation/home_shell.dart';
import 'package:customer/features/notifications/application/notification_inbox.dart';
import 'package:customer/features/notifications/presentation/notifications_page.dart';
import 'package:customer/features/profile/presentation/profile_setup_page.dart';
import 'package:customer/features/rides/presentation/cancel_ride_sheets.dart';
import 'package:customer/features/rides/presentation/rate_ride_page.dart';
import 'package:customer/features/rides/presentation/ride_history_tab.dart';
import 'package:customer/features/splash/presentation/splash_page.dart';
import 'package:customer/features/student/presentation/student_perks_showcase_page.dart';
import 'package:customer/features/student/presentation/student_verification_screen.dart';
import 'package:customer/l10n/app_localizations.dart';

// ---------------------------------------------------------------- realistic Hyderabad data

const _pickup = PlacePoint(
  name: 'Hitech City Metro Station',
  address: 'Hitech City Metro Station, Madhapur, Hyderabad, Telangana 500081',
  lat: 17.4435,
  lng: 78.3772,
);
const _drop = PlacePoint(
  name: 'Charminar',
  address: 'Charminar, Char Kaman, Ghansi Bazaar, Hyderabad, Telangana 500002',
  lat: 17.3616,
  lng: 78.4747,
);

const _welcome50 = CouponOffer(
  code: 'WELCOME50',
  title: 'Welcome offer: 50% off your first ride',
  description: 'Up to ₹50 off on Bike and Auto',
  discountType: 'percentage',
  discountValue: 50,
  maxDiscountPaise: 5000,
  minFarePaise: 4000,
  serviceTypes: ['bike', 'auto'],
  remainingUserUses: 1,
);
const _shakthiOffer = CouponOffer(
  code: 'SHAKTHI50',
  title: 'Prila Shakthi: 50% off on Wednesdays',
  discountType: 'percentage',
  discountValue: 50,
  maxDiscountPaise: 5000,
  requiresShakthi: true,
  daysOfWeek: [3],
  remainingUserUses: 1,
);
const _bikeFlat = CouponOffer(
  code: 'BIKE30',
  title: 'Bike ₹30 off',
  discountType: 'flat',
  discountValue: 3000,
  minFarePaise: 7000,
  serviceTypes: ['bike'],
  remainingTodayUses: 2,
);
const _offers = [_welcome50, _shakthiOffer, _bikeFlat];

const _wallet = WalletSummary(
  creditsPaise: 12550,
  promos: [
    PromoOffer(
      code: 'WELCOME50',
      title: 'Welcome offer',
      description: '50% off your first ride',
    ),
    PromoOffer(
      code: 'ZEROSURGE',
      title: 'Zero surge',
      description: 'First 3 rides',
    ),
  ],
  referralCode: 'SAI-9',
  referralRewardPaise: 2500,
  riderName: 'Sai Krishna',
  riderRating: 4.9,
);

Map<String, dynamic> _ride(String status, {Map<String, dynamic>? extra}) => {
  'id': 'r1',
  'status': status,
  'serviceType': 'bike',
  'fareTotalPaise': 4425,
  'paymentMethod': 'cash',
  'createdAt': '2026-12-14T08:29:00.000Z',
  'couponCode': 'WELCOME50',
  'pickup': {
    'name': _pickup.name,
    'address': _pickup.address,
    'lat': _pickup.lat,
    'lng': _pickup.lng,
  },
  'drop': {
    'name': _drop.name,
    'address': _drop.address,
    'lat': _drop.lat,
    'lng': _drop.lng,
  },
  'timeline': [
    {'at': '2026-12-14T08:33:00.000Z', 'to': 'in_progress'},
    {'at': '2026-12-14T08:57:00.000Z', 'to': 'completed'},
  ],
  'fare': {
    'baseFarePaise': 3000,
    'distancePaise': 4000,
    'timePaise': 0,
    'discountPaise': 3000,
    'platformFeePaise': 425,
    'totalPaise': 4425,
    'couponCode': 'WELCOME50',
  },
  'pilot': {
    'name': 'Ravi Kumar',
    'vehicleType': 'bike',
    'vehicleNumber': 'TS09AB1234',
    'rating': 4.8,
  },
  ...?extra,
};

// ---------------------------------------------------------------- fakes

class _MemStore extends SecureStore {
  _MemStore() : super();
  final data = <String, String>{};
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> delete(String key) async => data.remove(key);
}

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(
      BootstrapConfig.fromJson({
        'couponsEnabled': true,
        'city': {
          'services': [
            {'type': 'bike', 'name': 'Bike Ride', 'order': 1},
            {'type': 'auto', 'name': 'Auto Ride', 'order': 2},
          ],
        },
      }),
    );
  }
}

/// Never finishes loading: keeps the splash on screen instead of routing away after its boot delay.
class _HangingBootstrap extends BootstrapController {
  _HangingBootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) => Completer<void>().future;
}

class _NoNetwork implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<List<int>>? s,
    Future<void>? c,
  ) async => throw DioException(
    requestOptions: o,
    type: DioExceptionType.connectionError,
  );
  @override
  void close({bool force = false}) {}
}

class _Rides extends RideRepository {
  _Rides() : super(Dio());
  @override
  Future<Map<String, dynamic>> estimate({
    required String serviceType,
    required double pickupLat,
    required double pickupLng,
    required String pickupName,
    required double dropLat,
    required double dropLng,
    required String dropName,
    String pickupAddress = '',
    String dropAddress = '',
    bool shakthi = false,
  }) async => {
    'quoteId': 'q-$serviceType',
    'shakthiRequested': shakthi,
    'fare': {'totalPaise': serviceType == 'auto' ? 11500 : 7400},
  };
}

class _RidesWithHistory extends _Rides {
  @override
  Future<List<Map<String, dynamic>>> history() async => [
    _ride('completed'),
    _ride(
      'completed',
      extra: {
        'id': 'r2',
        'serviceType': 'auto',
        'fareTotalPaise': 11500,
        'paymentMethod': 'upi',
        'createdAt': '2026-12-12T13:10:00.000Z',
        'pickup': {
          'name': 'Gachibowli Stadium',
          'address': 'Gachibowli, Hyderabad',
          'lat': 17.44,
          'lng': 78.35,
        },
        'drop': {
          'name': 'Secunderabad Railway Station',
          'address': 'Secunderabad, Telangana',
          'lat': 17.43,
          'lng': 78.50,
        },
      },
    ),
    _ride(
      'cancelled_by_rider',
      extra: {'id': 'r3', 'createdAt': '2026-12-10T05:02:00.000Z'},
    ),
  ];
}

class _Nearby extends NearbyPilotsRepository {
  _Nearby() : super(Dio());
  @override
  Future<(List<VehicleFix>, int?)> nearbyWithShakti({
    required double lat,
    required double lng,
    required String serviceType,
    double radiusKm = 5,
  }) async => (const <VehicleFix>[], null);
}

class _Coupons extends CouponRepository {
  _Coupons() : super(Dio());
  @override
  Future<List<CouponOffer>> available({
    String? citySlug,
    String? serviceType,
    String? paymentMethod,
    int? farePaise,
    bool? shakthiRequested,
  }) async => _offers;
  @override
  Future<CouponQuote> validate({
    required String code,
    required String serviceType,
    required int farePaise,
    required String paymentMethod,
    String? citySlug,
    bool shakthiRequested = false,
  }) async => CouponQuote(
    code: code,
    discountPaise: 3700,
    originalFarePaise: farePaise,
    finalFarePaise: farePaise - 3700,
  );
}

class _Places extends PlacesRepository {
  _Places() : super(Dio());
  @override
  Future<List<PlaceSuggestion>> autocomplete({
    required String query,
    required String sessionToken,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async => const [
    PlaceSuggestion(
      source: SuggestionSource.landmark,
      mainText: 'Charminar',
      secondaryText: 'Char Kaman, Ghansi Bazaar, Hyderabad',
      lat: 17.3616,
      lng: 78.4747,
    ),
    PlaceSuggestion(
      source: SuggestionSource.landmark,
      mainText: 'Charminar Bus Station',
      secondaryText: 'Moghalpura, Hyderabad, Telangana',
      lat: 17.3611,
      lng: 78.4736,
    ),
  ];
  @override
  Future<MyPlaces> mine() async => const MyPlaces(
    recents: [
      PlacePoint(
        name: 'Gachibowli Stadium',
        address: 'Gachibowli, Hyderabad',
        lat: 17.4401,
        lng: 78.3489,
      ),
      PlacePoint(
        name: 'Secunderabad Railway Station',
        address: 'Secunderabad, Telangana',
        lat: 17.4337,
        lng: 78.5010,
      ),
    ],
  );
}

class _DeniedLocation extends LocationService {
  const _DeniedLocation();
  @override
  Future<LocationResult> current({bool request = true}) async =>
      const LocationDenied();
}

/// Stand-in for the native Google Map: every call is a no-op and the map paints as an empty tinted box.
class _FakeMaps
    with MockPlatformInterfaceMixin
    implements GoogleMapsFlutterPlatform {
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
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => onPlatformViewCreated(creationId),
      );
    }
    return const ColoredBox(color: Color(0xFFE6E2D8));
  }

  @override
  dynamic noSuchMethod(Invocation i) {
    final n = i.memberName.toString();
    if (n.contains('"on')) return const Stream<Never>.empty();
    return Future<void>.value();
  }
}

// ---------------------------------------------------------------- screen catalogue

class _Screen {
  _Screen(this.name, this.build, {this.setup, this.extra = const []});
  final String name;
  final Widget Function() build;

  /// Seeds provider state (e.g. the booking draft) before the first frame.
  final void Function(ProviderContainer c)? setup;
  final List<Override> extra;
}

void _draft(
  ProviderContainer c, {
  String type = 'bike',
  String name = 'Bike Ride',
  bool withPickup = true,
}) {
  final n = c.read(bookingDraftProvider.notifier)
    ..start(serviceType: type, serviceName: name, drop: _drop);
  if (withPickup) n.setPoint(TripEnd.pickup, _pickup);
}

Widget _ridePanel({required bool searching, bool shakthi = false}) => Scaffold(
  body: Align(
    alignment: Alignment.bottomCenter,
    child: SingleChildScrollView(
      child: RidePanel(
        statusLabel: searching ? 'Finding a pilot…' : 'Pilot is on the way',
        etaText: searching ? null : '4 min',
        isSearching: searching,
        reassigned: false,
        otp: searching ? null : '4821',
        fare: const {'totalPaise': 4425},
        fareText: '₹44',
        payAt: null,
        shakti: shakthi,
        pilot: searching
            ? null
            : const {
                'name': 'Ravi Kumar',
                'vehicleType': 'bike',
                'vehicleNumber': 'TS09AB1234',
                'rating': 4.8,
              },
        // pilotPhone is only sent while the pilot is on the way, so this is the Call button's fixture.
        onCallPilot: searching ? null : () {},
        pickup: _pickup.address,
        drop: _drop.address,
        // The same SOS + Cancel row the live tracking page shows (ride_tracking_page.dart); Call is on the pilot card.
        actions: [
          if (!searching)
            Row(
              children: [
                SosButton(onPressed: () {}),
                const SizedBox(width: PrilaSpace.md),
                Expanded(
                  child: Builder(
                    builder: (context) => PrilaButton(
                      kind: PrilaButtonKind.destructive,
                      minHeight: 54,
                      label: AppLocalizations.of(context).cancelRide,
                      onPressed: () {},
                    ),
                  ),
                ),
              ],
            )
          else
            Builder(
              builder: (context) => PrilaButton(
                kind: PrilaButtonKind.secondary,
                minHeight: 46,
                label: AppLocalizations.of(context).cancelRide,
                onPressed: () {},
              ),
            ),
        ],
      ),
    ),
  ),
);

/// Opens a modal bottom sheet over a plain scaffold on the first frame.
class _SheetHost extends StatefulWidget {
  const _SheetHost(this.open);
  final Future<void> Function(BuildContext) open;
  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

final _notifications = <Map<String, dynamic>>[
  {
    'id': 'n1',
    'category': 'ride',
    'title': 'Your pilot Ravi is arriving',
    'body': 'Bike TS 09 AB 1234 · 2 min away. Share OTP 4821.',
    'isRead': false,
    'createdAt': DateTime.now()
        .subtract(const Duration(minutes: 4))
        .toIso8601String(),
  },
  {
    'id': 'n2',
    'category': 'offer',
    'title': 'WELCOME50 is waiting for you',
    'body': '50% off your first ride, up to ₹50 on Bike and Auto.',
    'isRead': false,
    'createdAt': DateTime.now()
        .subtract(const Duration(hours: 3))
        .toIso8601String(),
  },
  {
    'id': 'n3',
    'category': 'ride',
    'title': 'Trip completed · ₹44.25',
    'body': 'Hitech City Metro Station to Charminar. Rate your pilot.',
    'isRead': true,
    'createdAt': DateTime.now()
        .subtract(const Duration(days: 1))
        .toIso8601String(),
  },
];

final _screens = <_Screen>[
  _Screen('home', () => const HomeShell()),
  _Screen('ride_history', () => const Scaffold(body: RideHistoryTab())),
  _Screen('account', () => Scaffold(body: AccountTab(onSelectTab: (_) {}))),
  _Screen('saved_places', () => const SavedPlacesPage()),
  _Screen(
    'notifications',
    () => const NotificationsPage(),
    extra: [
      inboxProvider.overrideWith(
        (ref, cat) async => (items: _notifications, unread: 2),
      ),
    ],
  ),
  _Screen('student_perks', () => const StudentPerksShowcasePage()),
  _Screen('student_verification', () => const StudentVerificationScreen()),
  _Screen(
    'splash',
    () => const SplashPage(),
    extra: [bootstrapProvider.overrideWith((ref) => _HangingBootstrap(ref))],
  ),
  _Screen('profile_setup', () => const ProfileSetupPage()),
  _Screen('rate_ride', () => const RateRidePage(rideId: 'r1')),
  _Screen(
    'cancel_searching',
    () => _SheetHost((c) => showCancelSearchingSheet(c, rideId: 'r1')),
  ),
  _Screen(
    'cancel_assigned',
    () => _SheetHost(
      (c) => showCancelAssignedSheet(c, rideId: 'r1', feePaise: 2000),
    ),
  ),
  _Screen('wallet', () => const Scaffold(body: WalletTab())),
  _Screen('coupons', () => const CouponsPage()),
  _Screen(
    'confirm_bike',
    () => const ConfirmRidePage(),
    setup: (c) {
      _draft(c);
      c.read(pendingCouponProvider.notifier).state = 'WELCOME50';
    },
  ),
  _Screen(
    'confirm_auto',
    () => const ConfirmRidePage(),
    setup: (c) => _draft(c, type: 'auto', name: 'Auto Ride'),
  ),
  _Screen(
    'search_place',
    () => const SearchPlacePage(),
    setup: (c) => c
        .read(bookingDraftProvider.notifier)
        .start(serviceType: 'bike', serviceName: 'Bike Ride'),
  ),
  _Screen('ride_searching', () => _ridePanel(searching: true)),
  _Screen('ride_pilot_assigned', () => _ridePanel(searching: false)),
  _Screen(
    'ride_pilot_assigned_shakthi',
    () => _ridePanel(searching: false, shakthi: true),
  ),
  _Screen(
    'ride_complete',
    () => RideCompleteView(
      ride: _ride('completed'),
      onRate: () {},
      onDone: () {},
    ),
  ),
  _Screen('trip_details', () => TripDetailsPage(trip: _ride('completed'))),
  _Screen(
    'trip_details_cancelled',
    () => TripDetailsPage(trip: _ride('cancelled_by_rider')),
  ),
  _Screen('profile', () => const ProfilePage()),
  _Screen('settings', () => const SettingsPage()),
  _Screen('login', () => const PhoneLoginPage()),
  _Screen('otp', () => const OtpPage(phone: '9876543210')),
  _Screen('permissions', () => const PermissionsPage()),
  _Screen('maintenance', () => const MaintenancePage()),
  _Screen('update_required', () => const UpdatePage(requiredUpdate: true)),
  _Screen(
    'coupon_sheet',
    () => Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: CouponSheet(
          offers: _offers,
          appliedCode: 'WELCOME50',
          appliedSaving: '₹37',
          onApply: (_) async => null,
          onRemove: () {},
        ),
      ),
    ),
  ),
];

// ---------------------------------------------------------------- harness

// Optional knobs (flutter test --dart-define=W=360 --dart-define=H=800 --dart-define=S=200 --dart-define=TAG=p360_s200):
// logical size, text scale in percent, and the output sub-folder under test/screen_previews/.
const int _w = int.fromEnvironment('W', defaultValue: 390);
const int _h = int.fromEnvironment('H', defaultValue: 844);
const double _scale = int.fromEnvironment('S', defaultValue: 100) / 100;
const String _tag = String.fromEnvironment('TAG', defaultValue: 'p390');

enum _Variant {
  lightEn('light_en', Locale('en'), false),
  darkEn('dark_en', Locale('en'), true),
  lightTe('light_te', Locale('te'), false),
  darkTe('dark_te', Locale('te'), true);

  const _Variant(this.tag, this.locale, this.dark);
  final String tag;
  final Locale locale;
  final bool dark;
}

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

const _teluguFallback = ['PreviewTelugu'];

TextStyle? _fb(TextStyle? s) =>
    s?.copyWith(fontFamilyFallback: _teluguFallback);

ButtonStyle? _btn(ButtonStyle? s) {
  final ts = s?.textStyle?.resolve(const {});
  return ts == null
      ? s
      : s!.copyWith(textStyle: WidgetStatePropertyAll(_fb(ts)));
}

ThemeData _theme(bool dark) {
  final t = dark ? PrilaTheme.dark() : PrilaTheme.light();
  // The app ships no Telugu glyphs (Android falls back to Noto Sans Telugu). flutter_test has no system fallback,
  // so mirror it by adding a Telugu-capable font to every text style the theme defines.
  return t.copyWith(
    textTheme: t.textTheme.apply(fontFamilyFallback: _teluguFallback),
    primaryTextTheme: t.primaryTextTheme.apply(
      fontFamilyFallback: _teluguFallback,
    ),
    appBarTheme: t.appBarTheme.copyWith(
      titleTextStyle: _fb(t.appBarTheme.titleTextStyle),
    ),
    textButtonTheme: TextButtonThemeData(style: _btn(t.textButtonTheme.style)),
    filledButtonTheme: FilledButtonThemeData(
      style: _btn(t.filledButtonTheme.style),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: _btn(t.elevatedButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _btn(t.outlinedButtonTheme.style),
    ),
    chipTheme: t.chipTheme.copyWith(labelStyle: _fb(t.chipTheme.labelStyle)),
    dialogTheme: t.dialogTheme.copyWith(
      titleTextStyle: _fb(t.dialogTheme.titleTextStyle),
      contentTextStyle: _fb(t.dialogTheme.contentTextStyle),
    ),
    snackBarTheme: t.snackBarTheme.copyWith(
      contentTextStyle: _fb(t.snackBarTheme.contentTextStyle),
    ),
    listTileTheme: t.listTileTheme.copyWith(
      titleTextStyle: _fb(t.listTileTheme.titleTextStyle),
      subtitleTextStyle: _fb(t.listTileTheme.subtitleTextStyle),
    ),
    inputDecorationTheme: t.inputDecorationTheme.copyWith(
      hintStyle: _fb(t.inputDecorationTheme.hintStyle),
      labelStyle: _fb(t.inputDecorationTheme.labelStyle),
      errorStyle: _fb(t.inputDecorationTheme.errorStyle),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleMapsFlutterPlatform.instance = _FakeMaps();
    await _loadFont('PlusJakartaSans', [
      'assets/fonts/PlusJakartaSans-Regular.ttf',
      'assets/fonts/PlusJakartaSans-Medium.ttf',
      'assets/fonts/PlusJakartaSans-SemiBold.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
    ]);
    // Lucide icons ship as a package font; flutter_test does not load it by itself (icons would be tofu boxes).
    final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      );
    await lucide.load();
    final cupertino = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(
        rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
      );
    await cupertino.load();
    final material = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await material.load();
    for (final p in const [
      'C:/Windows/Fonts/Nirmala.ttc',
      'C:/Windows/Fonts/NirmalaB.ttc',
    ]) {
      if (File(p).existsSync()) {
        await _loadFont('PreviewTelugu', [p]);
        break;
      }
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Google Maps is a native platform view: stub the channel so the map area renders as an empty box
    // instead of throwing (the surrounding Flutter UI is what these previews are for).
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final ch in const [
      'plugins.flutter.dev/google_maps_android_0',
      'plugins.flutter.dev/google_maps_android_1',
      'flutter.baseflow.com/geolocator',
      'flutter.baseflow.com/geolocator_service_updates',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(ch), (call) async {
        switch (call.method) {
          case 'isLocationServiceEnabled':
            return true;
          case 'checkPermission':
          case 'requestPermission':
            return 2; // whileInUse
          case 'getLastKnownPosition':
          case 'getCurrentPosition':
            return <String, Object?>{
              'latitude': _pickup.lat,
              'longitude': _pickup.lng,
              'timestamp': DateTime.now().millisecondsSinceEpoch,
              'accuracy': 8.0,
              'altitude': 540.0,
              'heading': 0.0,
              'speed': 0.0,
              'speed_accuracy': 0.0,
              'altitude_accuracy': 0.0,
              'heading_accuracy': 0.0,
            };
        }
        return null;
      });
    }
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async {
        switch (call.method) {
          case 'checkPermissionStatus':
          case 'checkServiceStatus':
            return 1; // granted / enabled
          case 'requestPermissions':
            return <int, int>{};
        }
        return null;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('flutter/platform_views'),
      (call) async {
        switch (call.method) {
          case 'create':
            return 0;
          case 'resize':
            return <String, Object?>{'width': 390.0, 'height': 844.0};
          default:
            return null;
        }
      },
    );
  });

  for (final v in _Variant.values) {
    for (final s in _screens) {
      testWidgets('${s.name} · ${v.tag}', skip: !autoUpdateGoldenFiles, (
        tester,
      ) async {
        tester.view.physicalSize = const Size(_w * 2.0, _h * 2.0);
        tester.view.devicePixelRatio = 2;
        // Typical phone: 47px status bar and 34px home indicator (logical), so SafeArea screens look like production.
        tester.view.padding = const FakeViewPadding(top: 94, bottom: 68);
        tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 68);
        addTearDown(tester.view.reset);

        final container = ProviderContainer(
          overrides: [
            secureStoreProvider.overrideWithValue(_MemStore()),
            riderPhoneProvider.overrideWith((ref) async => '9876543210'),
            bootstrapProvider.overrideWith((ref) => _Bootstrap(ref)),
            dioProvider.overrideWithValue(
              Dio()..httpClientAdapter = _NoNetwork(),
            ),
            rideRepositoryProvider.overrideWithValue(_RidesWithHistory()),
            couponRepositoryProvider.overrideWithValue(_Coupons()),
            nearbyPilotsRepositoryProvider.overrideWithValue(_Nearby()),
            placesRepositoryProvider.overrideWithValue(_Places()),
            locationServiceProvider.overrideWithValue(const _DeniedLocation()),
            walletSummaryProvider.overrideWith((ref) async => _wallet),
            ...s.extra,
            couponsEnabledProvider.overrideWithValue(true),
            availableCouponsProvider.overrideWith((ref) async => _offers),
          ],
        );
        addTearDown(container.dispose);
        s.setup?.call(container);

        final router = GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => s.build())],
          errorBuilder: (_, _) => const Scaffold(body: SizedBox()),
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: const ValueKey('shot'),
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                builder: (c, child) => MediaQuery.withClampedTextScaling(
                  minScaleFactor: _scale,
                  maxScaleFactor: _scale,
                  child: child!,
                ),
                routerConfig: router,
                theme: _theme(false),
                darkTheme: _theme(true),
                themeMode: v.dark ? ThemeMode.dark : ThemeMode.light,
                locale: v.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
              ),
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        // Bundled PNG/SVG assets decode on the real event loop; give them a moment, then paint.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        // Overflow errors (yellow/black stripes) are the very thing we want to see: report, don't hide.
        final err = tester.takeException();
        if (err != null) {
          // ignore: avoid_print
          print('!! ${s.name} · ${v.tag}: $err');
        }
        await expectLater(
          find.byKey(const ValueKey('shot')),
          matchesGoldenFile('screen_previews/$_tag/${s.name}__${v.tag}.png'),
        );
      });
    }
  }
}
