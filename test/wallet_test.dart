import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/l10n/app_localizations.dart';

Widget host(
  Widget child, {
  WalletSummary summary = WalletSummary.empty,
  Locale locale = const Locale('en'),
  List<Override> extra = const [],
}) =>
    ProviderScope(
      overrides: [walletSummaryProvider.overrideWith((ref) async => summary), ...extra],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (c, w) => MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: w!),
        home: Scaffold(body: child),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('wallet data is parsed defensively (never a made-up number)', () {
    test('valid payload', () {
      final w = WalletSummary.fromJson({
        'creditsPaise': 12550,
        'promos': [
          {'code': 'prila15', 'title': 'Zero surge', 'description': 'First 3 rides'},
          {'code': 'bad code!'}, // invalid shape → dropped
        ],
        'referral': {'code': 'sai-9', 'rewardPaise': 2500},
        'rider': {'name': 'Sai', 'rating': 4.9},
      });
      expect(w.creditsPaise, 12550);
      expect(w.promos.map((p) => p.code), ['PRILA15']);
      expect(w.referralCode, 'SAI-9');
      expect(w.referralRewardPaise, 2500);
      expect(w.riderName, 'Sai');
      expect(w.riderRating, 4.9);
    });

    test('empty / garbage → zero credits, no promos, no code, no rating', () {
      for (final j in [<String, dynamic>{}, {'creditsPaise': 'x', 'promos': 'y', 'referral': 3, 'rider': 'z'}, {'creditsPaise': -50, 'rider': {'rating': 9}}]) {
        final w = WalletSummary.fromJson(j);
        expect(w.creditsPaise, 0);
        expect(w.promos, isEmpty);
        expect(w.referralCode, isNull);
        expect(w.riderRating, isNull);
      }
    });

    test('promo code normalisation', () {
      expect(PromoOffer.normalizeCode('  prila15 '), 'PRILA15');
      expect(PromoOffer.normalizeCode('ab'), isNull); // too short
      expect(PromoOffer.normalizeCode('<script>'), isNull);
      expect(PromoOffer.normalizeCode(null), isNull);
    });
  });

  for (final size in const [Size(320, 568), Size(390, 844), Size(844, 390), Size(768, 1024)]) {
    for (final locale in const [Locale('en'), Locale('te')]) {
      testWidgets('wallet tab renders without overflow (${locale.languageCode}, $size, 1.3x text)', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(host(const WalletTab(), locale: locale));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('₹0'), findsOneWidget);
      });
    }
  }

  testWidgets('credits show the server balance (paise only when non-zero); coupon count pill appears', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(
      const WalletTab(),
      summary: const WalletSummary(creditsPaise: 12550),
      // The count comes from the new Coupons API (GET /coupons/available), not the legacy wallet promos.
      extra: [
        couponsEnabledProvider.overrideWithValue(true),
        availableCouponsProvider.overrideWith(
          (ref) async => const [CouponOffer(code: 'WELCOME50', title: 'Welcome'), CouponOffer(code: 'SHAKTHI50', title: 'Wednesday Shakthi')],
        ),
      ],
    ));
    await tester.pump();
    expect(find.text('₹125.50'), findsOneWidget);
    expect(find.text('2 active'), findsOneWidget); // active count badge
    expect(find.byKey(const ValueKey('wallet-coupon-banner')), findsOneWidget);
    expect(find.text('Welcome ready to use'), findsOneWidget);
    expect(find.text('Rider referral rewards appear as ride coupons below'), findsNothing); // balance > 0
  });

  testWidgets('zero credits + referral coupon: helper note, 1 active badge and banner; no coupons: no banner', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const WalletTab(), extra: [
      couponsEnabledProvider.overrideWithValue(true),
      availableCouponsProvider.overrideWith((ref) async => const [CouponOffer(code: 'REF30', title: 'Referral Reward - ₹30 Off')]),
    ]));
    await tester.pump();
    await tester.pump();
    expect(find.text('Rider referral rewards appear as ride coupons below'), findsOneWidget);
    expect(find.text('1 active'), findsOneWidget);
    expect(find.text('Referral Reward - ₹30 Off ready to use'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(const WalletTab(), extra: [
      couponsEnabledProvider.overrideWithValue(true),
      availableCouponsProvider.overrideWith((ref) async => const <CouponOffer>[]),
    ]));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('wallet-coupon-banner')), findsNothing);
  });

  testWidgets('tapping UPI makes it the default payment method (cash is the default)', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const WalletTab()));
    await tester.pump();
    final container = ProviderScope.containerOf(tester.element(find.byType(WalletTab)));
    expect(container.read(paymentPrefProvider), PaymentPref.cash);
    await tester.tap(find.text('UPI Scan and Pay'));
    await tester.pump();
    expect(container.read(paymentPrefProvider), PaymentPref.upi);
  });
}
