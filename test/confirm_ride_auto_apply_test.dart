import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/booking/presentation/confirm_ride_page.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/l10n/app_localizations.dart';

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(BootstrapConfig.fromJson({
      'couponsEnabled': true,
      'city': {
        'services': [
          {'type': 'bike', 'name': 'Bike Ride', 'order': 1},
          {'type': 'auto', 'name': 'Auto Ride', 'order': 2},
        ],
      },
    }));
  }
}

class _NoNetwork implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? s, Future<void>? c) async =>
      throw DioException(requestOptions: o, type: DioExceptionType.connectionError);
  @override
  void close({bool force = false}) {}
}

/// Fares: bike ₹50, auto ₹80. Every number the page shows comes from here, like the real server.
class _Rides extends RideRepository {
  _Rides({this.cancelDuesPaise}) : super(Dio());
  final int? cancelDuesPaise;
  final booked = <String?>[];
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
    'shakthiRequested': false,
    'fare': {'totalPaise': serviceType == 'auto' ? 8000 : 5000},
    'cancelDuesPaise': ?cancelDuesPaise,
  };

  @override
  Future<Map<String, dynamic>> book({
    required String quoteId,
    required String idempotencyKey,
    String? payAt,
    String? couponCode,
  }) async {
    booked.add(couponCode);
    return {'id': 'r1'};
  }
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

/// SAVE10 saves ₹10, BIG25 ₹25 (the best), DEAD30 would save ₹30 but the server refuses it today.
class _Coupons extends CouponRepository {
  _Coupons() : super(Dio());
  static const _saves = {'SAVE10': 1000, 'BIG25': 2500, 'DEAD30': 3000, 'QUEUED5': 500};
  final validated = <String>[];

  @override
  Future<List<CouponOffer>> available({
    String? citySlug,
    String? serviceType,
    String? paymentMethod,
    int? farePaise,
    bool? shakthiRequested,
  }) async => [
    const CouponOffer(code: 'SAVE10', title: 'Save 10', discountPaise: 1000),
    const CouponOffer(code: 'BIG25', title: 'Big 25', discountPaise: 2500),
    // The auto service has no BIG25: only SAVE10 applies there.
    if (serviceType != 'auto') const CouponOffer(code: 'DEAD30', title: 'Dead 30', discountPaise: 3000),
  ].where((o) => !(serviceType == 'auto' && o.code == 'BIG25')).toList();

  @override
  Future<CouponQuote> validate({
    required String code,
    required String serviceType,
    required int farePaise,
    required String paymentMethod,
    String? citySlug,
    bool shakthiRequested = false,
  }) async {
    validated.add(code);
    if (code == 'DEAD30' || (code == 'BIG25' && serviceType == 'auto')) {
      throw const ServerFailure('Not today', code: 'COUPON_NOT_TODAY');
    }
    final d = _saves[code]!;
    return CouponQuote(code: code, discountPaise: d, originalFarePaise: farePaise, finalFarePaise: farePaise - d);
  }
}

const _a = PlacePoint(name: 'A', address: 'A', lat: 17.40, lng: 78.40);
const _b = PlacePoint(name: 'B', address: 'B', lat: 17.45, lng: 78.45);

Future<({_Rides rides, _Coupons coupons, ProviderContainer container})> _open(
  WidgetTester tester, {
  String? queued,
  PlacePoint drop = _b,
  Locale locale = const Locale('en'),
  bool dark = false,
  double scale = 1,
  double width = 390,
  int? cancelDuesPaise,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final rides = _Rides(cancelDuesPaise: cancelDuesPaise);
  final coupons = _Coupons();
  final dio = Dio()..httpClientAdapter = _NoNetwork();
  final container = ProviderContainer(overrides: [
    bootstrapProvider.overrideWith((ref) => _Bootstrap(ref)),
    dioProvider.overrideWithValue(dio),
    rideRepositoryProvider.overrideWithValue(rides),
    couponRepositoryProvider.overrideWithValue(coupons),
    nearbyPilotsRepositoryProvider.overrideWithValue(_Nearby()),
    pendingCouponProvider.overrideWith((ref) => queued),
  ]);
  addTearDown(container.dispose);
  container.read(bookingDraftProvider.notifier)
    ..start(serviceType: 'bike', serviceName: 'Bike Ride', drop: drop)
    ..setPoint(TripEnd.pickup, _a);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, _) => const ConfirmRidePage()),
    GoRoute(path: '/ride/:id', builder: (_, _) => const Scaffold(body: Text('ride page'))),
  ]);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      routerConfig: router,
      theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    ),
  ));
  // quotes -> offers -> validate
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
  return (rides: rides, coupons: coupons, container: container);
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

/// The applied coupon shows once, in the footer's coupon cell, as "₹X off" (no floating pill above the footer).
final _chip = find.byWidgetPredicate((w) => w is Text && RegExp(r'^₹\d+ off$').hasMatch(w.data ?? ''));
final _cell = find.byKey(const ValueKey('footer-coupon'));

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(_cell);
  await tester.pumpAndSettle();
}

/// Footer coupon cell -> sheet -> Remove.
Future<void> _tapRemove(WidgetTester tester) async {
  await _openSheet(tester);
  await tester.tap(find.byKey(const ValueKey('coupon-remove')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('no pick: the offer with the highest server saving is auto-applied and shown as a chip', (tester) async {
    final r = await _open(tester);
    // DEAD30 (₹30) is the biggest but the server refuses it today: BIG25 is next.
    expect(r.coupons.validated, ['DEAD30', 'BIG25']);
    // One place only: the footer cell reads "₹25 off"; the old floating pill is gone.
    expect(_chip, findsOneWidget);
    expect(find.text('₹25 off'), findsOneWidget);
    expect(find.byKey(const ValueKey('coupon-pill')), findsNothing);
    expect(find.textContaining('BIG25'), findsNothing); // the code is not crammed into the half-width cell
    // The sheet has the full control: applied summary + Remove, then the other offers.
    await _openSheet(tester);
    expect(find.byKey(const ValueKey('coupon-applied-row')), findsOneWidget);
    expect(find.text('BIG25 · Auto-applied · Saving ₹25'), findsOneWidget);
    expect(find.byKey(const ValueKey('coupon-remove')), findsOneWidget);
    expect(find.byKey(const ValueKey('coupon-code-field')), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Remove (in the sheet) removes it and auto-apply stays off for that quote; booking then sends no coupon', (tester) async {
    final r = await _open(tester);
    await _tapRemove(tester);
    expect(_chip, findsNothing);
    expect(find.text('Coupons'), findsWidgets); // the footer cell goes back to "Coupons"
    final checks = r.coupons.validated.length;
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 3)); // polls / refreshes must not bring it back
    }
    expect(_chip, findsNothing);
    expect(r.coupons.validated.length, checks);

    await tester.tap(find.text('Book Bike Ride'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(r.rides.booked, [null]);
    await _close(tester);
  });

  testWidgets('an earlier late-cancel fee is told before Book; nothing is shown without one', (tester) async {
    await _open(tester, cancelDuesPaise: 2000);
    expect(find.text('+ ₹20 cancellation fee from an earlier ride'), findsOneWidget);
    await _close(tester);
    await _open(tester, cancelDuesPaise: 0);
    expect(find.byKey(const ValueKey('cancel-dues')), findsNothing);
    await _close(tester);
    // Small phone, Telugu, big text: no overflow.
    await _open(tester, cancelDuesPaise: 2000, locale: const Locale('te'), scale: 1.3, width: 320);
    expect(find.byKey(const ValueKey('cancel-dues')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('switching service is a new quote: auto-apply is evaluated again for it', (tester) async {
    final r = await _open(tester);
    await _tapRemove(tester);
    expect(_chip, findsNothing);

    await tester.tap(find.text('Auto Ride'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    // Auto's only offer is SAVE10 (₹10): applied again after the earlier ×.
    expect(find.text('₹10 off'), findsOneWidget);

    await tester.tap(find.text('Book Auto Ride'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(r.rides.booked, ['SAVE10']); // couponCode sent on POST /rides
    await _close(tester);
  });

  testWidgets('a new route starts fresh: auto-apply is back on after a × on the previous one', (tester) async {
    await _open(tester);
    await _tapRemove(tester);
    expect(_chip, findsNothing);
    await _close(tester);

    await _open(tester, drop: const PlacePoint(name: 'C', address: 'C', lat: 17.5, lng: 78.5));
    expect(find.text('₹25 off'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('a code queued by Book now wins over auto-apply and is what gets booked', (tester) async {
    final r = await _open(tester, queued: 'QUEUED5');
    expect(r.coupons.validated.first, 'QUEUED5');
    expect(_chip, findsOneWidget);
    await _openSheet(tester);
    expect(find.textContaining('QUEUED5 · Saving'), findsOneWidget); // a manual pick: no "Auto-applied"
    expect(find.textContaining('Auto-applied'), findsNothing);
    await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
    await tester.pumpAndSettle();
    expect(find.textContaining('BIG25'), findsNothing);

    await tester.tap(find.text('Book Bike Ride'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(r.rides.booked, ['QUEUED5']);
    expect(r.container.read(pendingCouponProvider), isNull); // queue cleared after booking
    await _close(tester);
  });

  testWidgets('a queued code that does not qualify shows the reason and falls back to the best coupon', (tester) async {
    final r = await _open(tester, queued: 'DEAD30');
    expect(r.coupons.validated.first, 'DEAD30');
    expect(find.textContaining('DEAD30 was removed'), findsOneWidget);
    // Fallback skips the code the server just refused and takes the next best.
    expect(find.text('₹25 off'), findsOneWidget);
    await _close(tester);
  });

  for (final lang in ['en', 'te']) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('footer coupon cell: one line, no overflow ($lang, ${dark ? 'dark' : 'light'}, ${scale}x); first vehicle card not clipped',
            (tester) async {
          await _open(tester, locale: Locale(lang), dark: dark, scale: scale, width: 320);
          expect(tester.takeException(), isNull);
          // Localized "₹25 off" lives in the footer cell, once.
          expect(find.descendant(of: _cell, matching: find.textContaining('₹25')), findsOneWidget);
          expect(find.byKey(const ValueKey('coupon-pill')), findsNothing);
          final cell = tester.getRect(_cell);
          expect(cell.height, lessThanOrEqualTo(60));
          // The first vehicle card starts below the sheet's top edge (never cut off by the handle area).
          final firstCard = tester.getRect(find.text('Bike Ride').first);
          expect(firstCard.top, greaterThan(0));
          await _close(tester);
        });
      }
    }
  }
}
