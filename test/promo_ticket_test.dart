import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/ui/promo_ticket_bar.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/coupons/application/trip_coupon.dart';
import 'package:customer/features/home/presentation/home_coupon_ticket.dart';
import 'package:customer/features/wallet/coupons_page.dart';
import 'package:customer/l10n/app_localizations.dart';

const _offers = [
  CouponOffer(
    code: 'BIKE30',
    title: 'Bike 30',
    discountType: 'flat',
    discountValue: 3000,
    serviceTypes: ['bike'],
    discountPaise: 3000,
  ),
];

Widget _app(Widget child, {List<Override> overrides = const [], Locale locale = const Locale('en'), bool dark = false, double scale = 1}) {
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, _) => Scaffold(body: Align(alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.all(16), child: child)))),
    GoRoute(path: '/coupons', builder: (_, _) => const CouponsPage()),
  ]);
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
      theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
    ),
  );
}

List<Override> _on({bool enabled = true, List<CouponOffer> offers = _offers}) => [
      couponsEnabledProvider.overrideWithValue(enabled),
      availableCouponsProvider.overrideWith((ref) async => offers),
    ];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final ticket = find.byKey(const ValueKey('home-coupon-ticket'));

  testWidgets('shows one line "Get ₹30 off Bike rides"; hidden when coupons are off or there are no offers', (tester) async {
    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on()));
    await tester.pump();
    await tester.pump();
    expect(ticket, findsOneWidget);
    expect(find.text('Get ₹30 off Bike rides'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on(enabled: false)));
    await tester.pump();
    await tester.pump();
    expect(ticket, findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on(offers: const [])));
    await tester.pump();
    await tester.pump();
    expect(ticket, findsNothing);
  });

  testWidgets('tapping the body opens the Coupons page', (tester) async {
    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on()));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('promo-ticket-body')));
    await tester.pumpAndSettle();
    expect(find.byType(CouponsPage), findsOneWidget);
  });

  /// A fresh app start: new container, same phone storage.
  Future<void> restart(WidgetTester tester, {List<CouponOffer> offers = _offers}) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on(offers: offers)));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('✕ gives selection haptic feedback, hides the ticket and survives an app restart', (tester) async {
    final haptics = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String?);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on()));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('promo-ticket-dismiss')));
    await tester.pump();
    await tester.pump();
    expect(haptics, contains('HapticFeedbackType.selectionClick'));
    expect(ticket, findsNothing);
    expect((await SharedPreferences.getInstance()).getStringList('seen_coupon_keys'), ['BIKE30:evergreen']);

    await restart(tester);
    expect(ticket, findsNothing);
  });

  testWidgets('opening the Coupons page marks offers seen: ticket gone on Home and after restart, still listed and auto-apply eligible',
      (tester) async {
    await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on()));
    await tester.pump();
    await tester.pump();
    expect(ticket, findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('promo-ticket-body'))); // body tap = navigation only
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('book-now-BIKE30')), findsOneWidget); // listed on the page
    expect(ProviderScope.containerOf(tester.element(find.byType(CouponsPage))).read(seenCouponsProvider), {'BIKE30:evergreen'});

    tester.element(find.byType(CouponsPage)).pop();
    await tester.pumpAndSettle();
    expect(ticket, findsNothing);

    await restart(tester);
    expect(ticket, findsNothing);
    // Seen only silences the Home nudge: the offer is still a valid auto-apply candidate.
    expect(bestAutoOffer(_offers)?.code, 'BIKE30');
  });

  testWidgets('Coupons page opened from elsewhere (Wallet / Account) also marks seen', (tester) async {
    await tester.pumpWidget(_app(const CouponsPage(), overrides: _on()));
    await tester.pumpAndSettle();
    expect((await SharedPreferences.getInstance()).getStringList('seen_coupon_keys'), ['BIKE30:evergreen']);
    await restart(tester);
    expect(ticket, findsNothing);
  });

  testWidgets('a new coupon, or a reactivated one with a new expiry, shows the ticket again; stale keys are pruned', (tester) async {
    SharedPreferences.setMockInitialValues({
      'seen_coupon_keys': ['BIKE30:evergreen', 'GONE99:evergreen'],
    });
    await restart(tester);
    expect(ticket, findsNothing); // BIKE30 already seen
    expect((await SharedPreferences.getInstance()).getStringList('seen_coupon_keys'), ['BIKE30:evergreen']); // GONE99 pruned

    const fresh = CouponOffer(code: 'NEW10', title: 'New 10', discountType: 'percentage', discountValue: 10);
    await restart(tester, offers: [..._offers, fresh]);
    expect(ticket, findsOneWidget);
    expect(find.text('Get 10% off your rides'), findsOneWidget);

    // Same code, new expiry date = a new key = unseen again.
    final reactivated = CouponOffer(
      code: 'BIKE30',
      title: 'Bike 30',
      discountType: 'flat',
      discountValue: 3000,
      serviceTypes: const ['bike'],
      expiresAt: DateTime.utc(2027, 1, 31),
    );
    expect(couponSeenKey(reactivated), isNot(couponSeenKey(_offers.first)));
    await restart(tester, offers: [reactivated]);
    expect(ticket, findsOneWidget);
  });

  testWidgets('hugs its content: 48dp tall and well under full width on a 390px phone', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // (The test font is far wider than Plus Jakarta Sans, so use a short label.)
    await tester.pumpWidget(_app(
      Center(
        child: PromoTicketBar(
          key: const ValueKey('home-coupon-ticket'),
          headline: 'Get 10% off',
          onTap: () {},
          onDismiss: () {},
          semanticsLabel: 'x',
          dismissLabel: 'Close',
        ),
      ),
    ));
    await tester.pump();
    final size = tester.getSize(ticket);
    expect(size.height, 48); // full 48dp tap-target height
    expect(size.width, lessThan(390 * 0.8));
  });

  for (final lang in ['en', 'te']) {
    for (final dark in [false, true]) {
      testWidgets('no overflow at 320px and 1.3x text ($lang, ${dark ? 'dark' : 'light'}); ticket keeps 48dp tap targets', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_app(const HomeCouponTicket(), overrides: _on(), locale: Locale(lang), dark: dark, scale: 1.3));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(tester.getSize(ticket).height, lessThanOrEqualTo(52));
        // Body and ✕ are both real 48dp targets.
        expect(tester.getSize(find.byKey(const ValueKey('promo-ticket-dismiss'))).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(find.byKey(const ValueKey('promo-ticket-dismiss'))).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(find.byKey(const ValueKey('promo-ticket-body'))).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(ticket).width, lessThanOrEqualTo(320));
      });
    }
  }
}
