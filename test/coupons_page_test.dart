import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/booking/presentation/confirm_ride_page.dart';
import 'package:customer/features/booking/presentation/coupon_sheet.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/application/trip_coupon.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/domain/coupon_display.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/coupons_page.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/l10n/app_localizations.dart';

final _bike = CouponOffer(
  code: 'BIKE30',
  title: 'Bike ₹30 off',
  discountType: 'flat',
  discountValue: 3000,
  minFarePaise: 7000,
  serviceTypes: const ['bike'],
  remainingTodayUses: 2,
  expiresAt: DateTime(2026, 12, 14),
);
const _shakthi = CouponOffer(
  code: 'SHAKTHI50',
  title: 'Wednesday Shakthi 50% off',
  discountType: 'percentage',
  discountValue: 50,
  maxDiscountPaise: 5000,
  requiresShakthi: true,
  daysOfWeek: [3],
  remainingUserUses: 1,
);

List<Override> _overrides(bool on, List<CouponOffer> offers) => [
      walletSummaryProvider.overrideWith((ref) async => WalletSummary.empty),
      couponsEnabledProvider.overrideWithValue(on),
      availableCouponsProvider.overrideWith((ref) async => on ? offers : const []),
    ];

late ProviderContainer _container;
final _visited = <String>[];

Widget _app(Widget home, List<Override> overrides, {Locale locale = const Locale('en'), bool dark = false, double scale = 1}) {
  _visited.clear();
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(
        path: '/book',
        builder: (_, _) {
          _visited.add('/book');
          return const Scaffold(body: Text('search page'));
        },
      ),
      GoRoute(path: '/coupons', builder: (_, _) => const CouponsPage()),
    ],
  );
  return UncontrolledProviderScope(
    container: _container = ProviderContainer(overrides: overrides),
    child: MaterialApp.router(
      routerConfig: router,
      theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  _chipTests();

  group('CouponsPage', () {
    testWidgets('shows the inline code field, section label and Book now / Details on every offer', (tester) async {
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, [_bike, _shakthi])));
      await tester.pumpAndSettle();
      expect(find.text('Coupons'), findsOneWidget);
      expect(find.byKey(const ValueKey('coupon-code-input')), findsOneWidget);
      expect(find.text('Enter coupon code'), findsOneWidget);
      expect(find.text('Available coupons (2)'), findsOneWidget);
      expect(find.text('Book now'), findsNWidgets(2));
      expect(find.text('Details'), findsNWidgets(2));
      // Headline and meta lines come from real fields.
      expect(find.text('₹30 off Bike rides'), findsOneWidget);
      expect(find.text('50% off Prila Shakthi rides'), findsOneWidget);
      expect(find.text('2 left today · Min fare ₹70 · Bike'), findsOneWidget);
      expect(find.text('1 left · Up to ₹50 off'), findsOneWidget);
      expect(find.text('Every Wednesday (IST)'), findsOneWidget);
      expect(find.textContaining('Valid till 14 Dec 2026'), findsOneWidget);
    });

    testWidgets('card layout: Book now and Details share one row (slim pill), code pill, auto-apply hint, no refresh button', (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, [_bike])));
      await tester.pumpAndSettle();
      final book = tester.getRect(find.byKey(const ValueKey('book-now-BIKE30')));
      final details = tester.getRect(find.byKey(const ValueKey('details-BIKE30')));
      expect((book.center.dy - details.center.dy).abs(), lessThan(1)); // same row
      expect(details.left, greaterThan(book.right)); // Details to the right of Book now
      expect(book.height, lessThanOrEqualTo(40));
      expect(book.width, lessThan(160)); // not a full-width button
      expect(details.width, lessThan(120));
      expect(find.byKey(const ValueKey('coupons-terms-note')), findsOneWidget);
      expect(find.byKey(const ValueKey('code-pill-BIKE30')), findsOneWidget);
      expect(find.byKey(const ValueKey('coupons-refresh')), findsNothing);
      expect(find.text('Best eligible coupon auto-applies when you book'), findsOneWidget);
      // Pull-to-refresh stays wired.
      expect(find.byType(RefreshIndicator), findsOneWidget);
    });

    testWidgets('no auto-apply hint when there is nothing to apply', (tester) async {
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, const [])));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('coupons-auto-note')), findsNothing);
    });

    testWidgets('empty state keeps the inline code field', (tester) async {
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, const [])));
      await tester.pumpAndSettle();
      expect(find.text('No coupons available right now'), findsOneWidget);
      expect(find.byKey(const ValueKey('coupon-code-input')), findsOneWidget);
      expect(find.text('Book now'), findsNothing);
    });

    testWidgets('inline field is ready to type; Apply is inert when empty, queues the uppercase code, bad shapes are refused', (tester) async {
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, const [])));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('coupon-code-apply')));
      await tester.pump();
      expect(_container.read(pendingCouponProvider), isNull);
      await tester.enterText(find.byKey(const ValueKey('coupon-code-input')), 'a');
      await tester.pump(); // a frame passes between typing and tapping Apply
      await tester.tap(find.byKey(const ValueKey('coupon-code-apply')));
      await tester.pump();
      expect(find.text(AppLocalizations.of(tester.element(find.byType(CouponsPage))).codeInvalid), findsOneWidget);
      expect(_container.read(pendingCouponProvider), isNull);

      await tester.enterText(find.byKey(const ValueKey('coupon-code-input')), 'secret7');
      await tester.pump(); // a frame passes between typing and tapping Apply
      await tester.tap(find.byKey(const ValueKey('coupon-code-apply')));
      await tester.pumpAndSettle();
      expect(_container.read(pendingCouponProvider), 'SECRET7');
      expect(find.byKey(const ValueKey('coupon-saved')), findsOneWidget);
    });

    testWidgets('Book now queues THAT coupon and opens destination search', (tester) async {
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, [_bike, _shakthi])));
      await tester.pumpAndSettle();
      expect(_container.read(pendingCouponProvider), isNull);
      await tester.tap(find.byKey(const ValueKey('book-now-SHAKTHI50')));
      await tester.pumpAndSettle();
      expect(_container.read(pendingCouponProvider), 'SHAKTHI50');
      expect(find.text('search page'), findsOneWidget);
    });

    testWidgets('Details sheet shows the code, the terms, and Book with this coupon queues it', (tester) async {
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(true, [_bike])));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('details-BIKE30')));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(BottomSheet), matching: find.text('BIKE30')), findsOneWidget);
      expect(find.text('Minimum fare'), findsOneWidget);
      expect(find.text('₹70'), findsOneWidget);
      expect(find.text('Cash or UPI'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('book-with-coupon')));
      await tester.pumpAndSettle();
      expect(_container.read(pendingCouponProvider), 'BIKE30');
      expect(find.text('search page'), findsOneWidget);
    });

    testWidgets('couponsEnabled == false: Wallet hides Coupons rows and the page offers nothing', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const Scaffold(body: WalletTab()), _overrides(false, [_bike])));
      await tester.pumpAndSettle();
      expect(find.text('Coupons & Referrals'), findsOneWidget);
      expect(find.text('Coupons'), findsNothing);
      expect(find.text('Enter coupon code'), findsNothing);
    });

    testWidgets('couponsEnabled == false: the page itself offers no coupons or code entry', (tester) async {
      await tester.pumpWidget(_app(const CouponsPage(), _overrides(false, [_bike])));
      await tester.pumpAndSettle();
      expect(find.text('Book now'), findsNothing);
      expect(find.byKey(const ValueKey('coupon-code-input')), findsNothing);
    });

    for (final locale in const [Locale('en'), Locale('te')]) {
      for (final dark in [false, true]) {
        testWidgets('no overflow at 1.3x text (${locale.languageCode}, ${dark ? 'dark' : 'light'})', (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            _app(const CouponsPage(startWithCodeEntry: true), _overrides(true, [_bike, _shakthi]), locale: locale, dark: dark, scale: 1.3),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.byKey(const ValueKey('details-BIKE30')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('details-BIKE30')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('which coupon applies on Confirm Ride', () {
    CouponOffer o(String code, int? saving, {bool applicable = true}) =>
        CouponOffer(code: code, title: code, discountPaise: saving, applicable: applicable);

    test('no manual pick: the highest server-quoted saving (> 0) wins', () {
      expect(bestAutoOffer([o('A', 1000), o('B', 3000), o('C', 2000)])?.code, 'B');
    });

    test('ignores offers with no saving, a fare below their minimum, or already refused by the server', () {
      expect(bestAutoOffer([o('A', null), o('B', 0), o('C', 500, applicable: false)]), isNull);
      expect(bestAutoOffer([o('A', 1000), o('B', 3000)], skip: {'B'})?.code, 'A');
      expect(bestAutoOffer(const []), isNull);
    });

    test('a tie keeps the server order', () {
      expect(bestAutoOffer([o('FIRST', 1000), o('SECOND', 1000)])?.code, 'FIRST');
    });

    test('Book now sets the pending code the page validates first; without it nothing is queued', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(pendingCouponProvider), isNull); // → auto-apply path
      c.read(pendingCouponProvider.notifier).state = 'BIKE30'; // Book now → manual path
      expect(c.read(pendingCouponProvider), 'BIKE30');
    });
  });

  group('offer parsing and wording', () {
    test('new backend fields are parsed (remaining uses, cities, days, expiry)', () {
      final p = CouponOffer.tryParse({
        'code': 'wed50',
        'title': 'T',
        'discountType': 'percentage',
        'discountValue': 50,
        'maxDiscountPaise': 5000,
        'daysOfWeek': [3, 9, 'x'],
        'serviceTypes': ['bike'],
        'citySlugs': ['warangal'],
        'paymentMethods': ['upi'],
        'remainingUserUses': 1,
        'remainingTodayUses': null,
        'expiresAt': '2026-12-14T00:00:00.000Z',
      })!;
      expect(p.code, 'WED50');
      expect(p.daysOfWeek, [3]);
      expect(p.citySlugs, ['warangal']);
      expect(p.paymentMethods, ['upi']);
      expect(p.remainingUserUses, 1);
      expect(p.remainingTodayUses, isNull);
      expect(p.expiresAt, isNotNull);
    });

    testWidgets('Telugu headline and weekday render from the app strings', (tester) async {
      late AppLocalizations te;
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('te'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(builder: (c) {
          te = AppLocalizations.of(c);
          return const SizedBox();
        }),
      ));
      expect(couponHeadline(te, _shakthi), contains('50%'));
      expect(couponScheduleLine(te, _shakthi, 'te'), contains('బుధవారం'));
    });
  });
}

// ── Confirm Ride coupon chip ──
void _chipTests() {

  Widget host(Widget child, {Locale locale = const Locale('en'), bool dark = false}) => MaterialApp(
        theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: c!,
        ),
        home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
      );

  group('Confirm Ride coupon sheet and note', () {
    Widget sheetHost({required bool auto, required VoidCallback onRemove, Locale locale = const Locale('en'), bool dark = false}) =>
        host(
          Builder(
            builder: (context) => TextButton(
              key: const ValueKey('open-sheet'),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => CouponSheet(
                  offers: const [],
                  appliedCode: 'WELCOME50',
                  appliedSaving: '₹30',
                  appliedAuto: auto,
                  onApply: (_) async => null,
                  onRemove: onRemove,
                ),
              ),
              child: const Text('open'),
            ),
          ),
          locale: locale,
          dark: dark,
        );

    testWidgets('auto-applied summary with Remove; Remove calls back and closes the sheet', (tester) async {
      var removed = 0;
      await tester.pumpWidget(sheetHost(auto: true, onRemove: () => removed++));
      await tester.tap(find.byKey(const ValueKey('open-sheet')));
      await tester.pumpAndSettle();
      expect(find.text('WELCOME50 · Auto-applied · Saving ₹30'), findsOneWidget);
      expect(find.byKey(const ValueKey('coupon-code-field')), findsOneWidget); // manual entry stays below
      await tester.tap(find.byKey(const ValueKey('coupon-remove')));
      await tester.pumpAndSettle();
      expect(removed, 1);
      expect(find.byType(CouponSheet), findsNothing);
    });

    testWidgets('a manual pick says "CODE · Saving ₹30" (no Auto-applied)', (tester) async {
      await tester.pumpWidget(sheetHost(auto: false, onRemove: () {}));
      await tester.tap(find.byKey(const ValueKey('open-sheet')));
      await tester.pumpAndSettle();
      expect(find.text('WELCOME50 · Saving ₹30'), findsOneWidget);
    });

    testWidgets('the dropped-coupon note shows its reason', (tester) async {
      await tester.pumpWidget(host(const CouponNote(note: 'BIKE30 was removed: not valid for this trip.')));
      expect(find.byKey(const ValueKey('coupon-note')), findsOneWidget);
      expect(find.byKey(const ValueKey('coupon-pill')), findsNothing);
    });

    for (final locale in const [Locale('en'), Locale('te')]) {
      for (final dark in [false, true]) {
        testWidgets('sheet and note fit 320px at 1.3x (${locale.languageCode}, ${dark ? 'dark' : 'light'})', (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(sheetHost(auto: true, onRemove: () {}, locale: locale, dark: dark));
          await tester.tap(find.byKey(const ValueKey('open-sheet')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(host(
            const CouponNote(note: 'WELCOME50 was removed: This coupon is not valid for this trip.'),
            locale: locale,
            dark: dark,
          ));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
