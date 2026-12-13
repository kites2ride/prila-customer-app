import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/booking/presentation/coupon_sheet.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/application/trip_coupon.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/domain/coupon_messages.dart';
import 'package:customer/features/home/presentation/home_coupon_ticket.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/l10n/app_localizations.dart';

class _MockRepo extends Mock implements CouponRepository {}

Widget _host(Widget child, {List<Override> overrides = const [], Locale locale = const Locale('en')}) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    );

const _offers = [
  CouponOffer(code: 'SHAKTHI50', title: 'Wednesday Shakthi 50% off', requiresShakthi: true, discountPaise: 3000),
  CouponOffer(code: 'STUDENT10', title: 'Student 10% off', audience: 'students'),
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('couponsEnabled master switch (bootstrap)', () {
    test('off by default; read from the top level or from customerOffers', () {
      expect(BootstrapConfig.fromJson({}).couponsEnabled, isFalse);
      expect(BootstrapConfig.fromJson({'couponsEnabled': true}).couponsEnabled, isTrue);
      expect(
        BootstrapConfig.fromJson({'customerOffers': {'couponsEnabled': true}}).couponsEnabled,
        isTrue,
      );
      expect(BootstrapConfig.fromJson({'couponsEnabled': false, 'customerOffers': {}}).couponsEnabled, isFalse);
    });

    test('the legacy flags[coupons] no longer switches anything on', () {
      expect(BootstrapConfig.fromJson({'flags': {'coupons': true}}).couponsEnabled, isFalse);
    });

    test('the city slug is read for the coupon endpoints', () {
      expect(BootstrapConfig.fromJson({'city': {'slug': 'hyderabad', 'name': 'Hyderabad'}}).citySlug, 'hyderabad');
      expect(BootstrapConfig.fromJson({'city': {'slug': '  '}}).citySlug, isNull);
    });
  });

  group('server answers are parsed defensively', () {
    test('offers: code is normalised, savings only when positive, junk dropped', () {
      final o = CouponOffer.tryParse({
        'code': 'shakthi50',
        'title': 'Wednesday Shakthi 50% off',
        'discountPaise': 3000,
        'minFarePaise': 2000,
        'requiresShakthi': true,
        'applicable': false,
      })!;
      expect(o.code, 'SHAKTHI50');
      expect(o.discountPaise, 3000);
      expect(o.applicable, isFalse);
      expect(o.requiresShakthi, isTrue);
      expect(CouponOffer.tryParse({'code': 'bad code!'}), isNull);
      expect(CouponOffer.tryParse('x'), isNull);
      expect(CouponOffer.tryParse({'code': 'ABC', 'discountPaise': 0})!.discountPaise, isNull);
    });

    test('validate: needs code and every amount', () {
      final q = CouponQuote.tryParse({'code': 'welcome50', 'discountPaise': 3000, 'originalFarePaise': 7000, 'finalFarePaise': 4000})!;
      expect((q.code, q.discountPaise, q.originalFarePaise, q.finalFarePaise), ('WELCOME50', 3000, 7000, 4000));
      expect(CouponQuote.tryParse({'code': 'X1X', 'discountPaise': 3000}), isNull);
      expect(CouponQuote.tryParse({'code': 'X1X', 'discountPaise': 0, 'originalFarePaise': 1, 'finalFarePaise': 1}), isNull);
    });

    test('code normaliser', () {
      expect(CouponOffer.normalizeCode('  welcome50 '), 'WELCOME50');
      expect(CouponOffer.normalizeCode('ab'), isNull);
      expect(CouponOffer.normalizeCode('<script>'), isNull);
      expect(CouponOffer.normalizeCode(null), isNull);
    });
  });

  group('COUPON_* error codes are localised (English and Telugu)', () {
    for (final locale in const [Locale('en'), Locale('te')]) {
      test('every known code has its own message in ${locale.languageCode}', () async {
        final l10n = await AppLocalizations.delegate.load(locale);
        final generic = l10n.couponErrGeneric;
        final seen = <String>{};
        for (final code in couponErrorCodes) {
          final msg = couponErrorMessage(l10n, ServerFailure('server english text', code: code));
          expect(msg, isNotEmpty, reason: code);
          expect(msg, isNot(generic), reason: '$code fell through to the generic message');
          expect(msg, isNot('server english text'), reason: '$code leaked the server sentence');
          seen.add(msg);
        }
        // COUPON_NOT_TODAY / COUPON_DAY_NOT_ALLOWED share one message; everything else is distinct.
        expect(seen.length, couponErrorCodes.length - 1);
      });

      test('unknown code, network and plain codes (${locale.languageCode})', () async {
        final l10n = await AppLocalizations.delegate.load(locale);
        expect(couponErrorMessage(l10n, const ServerFailure('x', code: 'COUPON_SOMETHING_NEW')), l10n.couponErrGeneric);
        expect(couponErrorMessage(l10n, const NetworkFailure()), l10n.noInternet);
        expect(couponErrorMessage(l10n, 'COUPON_EXPIRED'), l10n.couponErrExpired);
      });
    }

    test('Telugu differs from English', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final te = await AppLocalizations.delegate.load(const Locale('te'));
      expect(te.couponErrExpired, isNot(en.couponErrExpired));
      expect(te.couponApplyRow, isNot(en.couponApplyRow));
    });
  });

  group('quote-change re-validation', () {
    late _MockRepo repo;
    setUp(() => repo = _MockRepo());

    void ok(int fare, int discount) => when(
          () => repo.validate(
            code: any(named: 'code'),
            serviceType: any(named: 'serviceType'),
            farePaise: any(named: 'farePaise'),
            paymentMethod: any(named: 'paymentMethod'),
            citySlug: any(named: 'citySlug'),
            shakthiRequested: any(named: 'shakthiRequested'),
          ),
        ).thenAnswer((_) async => CouponQuote(code: 'WELCOME50', discountPaise: discount, originalFarePaise: fare, finalFarePaise: fare - discount));

    test('still valid: the server numbers are returned untouched, with the trip facts sent', () async {
      ok(7000, 3000);
      final r = await checkCoupon(repo, 'WELCOME50', const TripFacts(type: 'bike', farePaise: 7000, shakthi: true), citySlug: 'hyderabad');
      expect(r, isA<CouponKept>());
      expect((r as CouponKept).quote.finalFarePaise, 4000);
      verify(
        () => repo.validate(
          code: 'WELCOME50',
          serviceType: 'bike',
          farePaise: 7000,
          paymentMethod: 'cash',
          citySlug: 'hyderabad',
          shakthiRequested: true,
        ),
      ).called(1);
    });

    test('switching to a service / fare the coupon does not cover clears it with the server code', () async {
      when(
        () => repo.validate(
          code: any(named: 'code'),
          serviceType: any(named: 'serviceType'),
          farePaise: any(named: 'farePaise'),
          paymentMethod: any(named: 'paymentMethod'),
          citySlug: any(named: 'citySlug'),
          shakthiRequested: any(named: 'shakthiRequested'),
        ),
      ).thenThrow(const ServerFailure('Add ₹50 or more', code: 'COUPON_MIN_FARE'));
      final r = await checkCoupon(repo, 'WELCOME50', const TripFacts(type: 'parcel', farePaise: 3000, shakthi: false));
      expect(r, isA<CouponCleared>());
      final cleared = r as CouponCleared;
      expect(cleared.code, 'WELCOME50');
      expect(cleared.failure.code, 'COUPON_MIN_FARE');
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      expect(couponErrorMessage(l10n, cleared.failure), l10n.couponErrMinFare);
    });

    test('Shakthi switched off: a Shakthi-only coupon is cleared', () async {
      when(
        () => repo.validate(
          code: any(named: 'code'),
          serviceType: any(named: 'serviceType'),
          farePaise: any(named: 'farePaise'),
          paymentMethod: any(named: 'paymentMethod'),
          citySlug: any(named: 'citySlug'),
          shakthiRequested: false,
        ),
      ).thenThrow(const ServerFailure('Shakthi only', code: 'COUPON_SHAKTHI_ONLY'));
      final r = await checkCoupon(repo, 'SHAKTHI50', const TripFacts(type: 'bike', farePaise: 7000, shakthi: false));
      expect((r as CouponCleared).failure.code, 'COUPON_SHAKTHI_ONLY');
    });

    test('no network is not a rejection: nothing is cleared for good, the check is retried later', () async {
      when(
        () => repo.validate(
          code: any(named: 'code'),
          serviceType: any(named: 'serviceType'),
          farePaise: any(named: 'farePaise'),
          paymentMethod: any(named: 'paymentMethod'),
          citySlug: any(named: 'citySlug'),
          shakthiRequested: any(named: 'shakthiRequested'),
        ),
      ).thenThrow(const NetworkFailure());
      expect(await checkCoupon(repo, 'WELCOME50', const TripFacts(type: 'bike', farePaise: 7000, shakthi: false)), isA<CouponUnchecked>());
    });

    test('the trip key changes with service, Shakthi, payment method and fare (and only then)', () {
      const base = TripFacts(type: 'bike', farePaise: 7000, shakthi: false);
      expect(base.key, const TripFacts(type: 'bike', farePaise: 7000, shakthi: false).key);
      expect(base.key, isNot(const TripFacts(type: 'auto', farePaise: 7000, shakthi: false).key));
      expect(base.key, isNot(const TripFacts(type: 'bike', farePaise: 7000, shakthi: true).key));
      expect(base.key, isNot(const TripFacts(type: 'bike', farePaise: 7500, shakthi: false).key));
      expect(base.key, isNot(const TripFacts(type: 'bike', farePaise: 7000, shakthi: false, paymentMethod: 'upi').key));
    });

    test('a quote that already carries a discount blocks coupons (no stacking)', () {
      expect(couponStackingBlocked({'totalPaise': 4000, 'discountPaise': 1000}), isTrue);
      expect(couponStackingBlocked({'totalPaise': 4000, 'couponCode': 'STUDENT1'}), isTrue);
      expect(couponStackingBlocked({'totalPaise': 7000, 'discountPaise': 0}), isFalse);
      expect(couponStackingBlocked(const {}), isFalse);
    });
  });

  group('couponsEnabled == false hides every coupon surface', () {
    List<Override> base(bool on) => [
          walletSummaryProvider.overrideWith((ref) async => WalletSummary.empty),
          couponsEnabledProvider.overrideWithValue(on),
          availableCouponsProvider.overrideWith((ref) async => on ? _offers : const []),
        ];

    testWidgets('Wallet: Coupons and Add coupon code rows are gone when off, present when on', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_host(const WalletTab(), overrides: base(false)));
      await tester.pump();
      expect(find.text('Coupons'), findsNothing);
      expect(find.text('Add coupon code'), findsNothing);
      expect(find.text('Add referral code'), findsOneWidget); // the rest of the section stays

      await tester.pumpWidget(_host(const WalletTab(), overrides: base(true)));
      await tester.pump();
      expect(find.text('Coupons'), findsOneWidget);
      expect(find.text('Add coupon code'), findsOneWidget);
    });

    testWidgets('Home: no ticket when off', (tester) async {
      await tester.pumpWidget(_host(const HomeCouponTicket(), overrides: base(false)));
      await tester.pump();
      expect(find.byKey(const ValueKey('home-coupon-ticket')), findsNothing);
    });

    testWidgets('Home: ticket shows the top offer as one line; a Student card on screen is not doubled', (tester) async {
      await tester.pumpWidget(_host(const HomeCouponTicket(), overrides: base(true)));
      await tester.pump();
      expect(find.byKey(const ValueKey('home-coupon-ticket')), findsOneWidget);
      expect(find.textContaining('Get '), findsOneWidget);
      expect(homeTicketOffer(_offers)!.code, _offers.first.code);
      final firstNonStudent = _offers.firstWhere((o) => o.audience != 'students');
      expect(homeTicketOffer(_offers, hideStudent: true)!.code, firstNonStudent.code);
      expect(homeTicketOffer(const []), isNull);
    });
  });

  group('Apply coupon sheet', () {
    testWidgets('shows server savings in rupees and the localised reason when the server says no', (tester) async {
      Object? failure = const ServerFailure('Valid only on Wednesdays', code: 'COUPON_NOT_TODAY');
      await tester.pumpWidget(_host(
        Builder(
          builder: (ctx) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: ctx,
              isScrollControlled: true,
              builder: (_) => CouponSheet(offers: _offers, onApply: (code) async => failure),
            ),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Save ₹30'), findsOneWidget); // server-returned saving, whole rupees
      expect(find.text('SHAKTHI50'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('coupon-code-field')), 'welcome50');
      await tester.tap(find.byKey(const ValueKey('coupon-apply')));
      await tester.pumpAndSettle();
      expect(find.text('This coupon is not valid today.'), findsOneWidget); // not the server's sentence
      expect(find.text('Valid only on Wednesdays'), findsNothing);

      failure = null; // accepted → the sheet closes
      await tester.tap(find.byKey(const ValueKey('coupon-apply')));
      await tester.pumpAndSettle();
      expect(find.byType(CouponSheet), findsNothing);
    });

    testWidgets('empty state and Telugu render without overflow at 1.3x text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(1.3)),
        child: _host(CouponSheet(offers: const [], onApply: (_) async => null, appliedCode: 'WELCOME50', onRemove: () {}), locale: const Locale('te')),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('ఈ ట్రిప్‌కు ప్రస్తుతం కూపన్లు లేవు'), findsOneWidget);
    });
  });
}
