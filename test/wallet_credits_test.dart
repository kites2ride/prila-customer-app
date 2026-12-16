import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/referrals/data/referral_repository.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/features/referrals/presentation/customer_referral_page.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/prila_credits_page.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/l10n/app_localizations.dart';

class _FakeReferralRepo extends ReferralRepository {
  _FakeReferralRepo() : super(Dio());
  @override
  Future<ReferralOverview> fetch() async => ReferralOverview.empty;
  @override
  Future<ReferralConfig> getReferralConfig() async => ReferralConfig.fallback;
}

Widget _host(WalletSummary summary, {String start = '/wallet'}) {
  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(path: '/wallet', builder: (_, __) => const Scaffold(body: WalletTab())),
      GoRoute(path: '/credits', builder: (_, __) => const PrilaCreditsPage()),
      GoRoute(path: '/referrals', builder: (_, __) => const CustomerReferralPage()),
      GoRoute(path: '/coupons', builder: (_, __) => const Scaffold(body: Text('coupons-stub', key: ValueKey('coupons-stub')))),
    ],
  );
  return ProviderScope(
    overrides: [
      walletSummaryProvider.overrideWith((ref) async => summary),
      referralRepositoryProvider.overrideWithValue(_FakeReferralRepo()),
    ],
    child: MaterialApp.router(
      theme: PrilaTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    ),
  );
}

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(390, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _settle(WidgetTester t) async {
  await t.pump();
  await t.pump();
  await t.pumpAndSettle();
}

WalletSummary _populated() => WalletSummary.fromJson({
      'creditsPaise': 3000,
      'creditLedger': [
        {'id': 'a', 'amountPaise': 3000, 'kind': 'referral', 'createdAt': '2026-12-10T10:00:00Z', 'reference': 'PRC4M81'},
        {'id': 'b', 'amountPaise': -1800, 'kind': 'ride_discount', 'createdAt': '2026-12-12T10:00:00Z'},
        {'id': 'c', 'amountPaise': 500, 'kind': 'cashback', 'createdAt': '2026-12-11T10:00:00Z'},
      ],
      'creditExpiry': {'paise': 3000, 'at': DateTime.now().add(const Duration(days: 30)).toIso8601String()},
    });

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('WalletSummary credit parsing', () {
    test('ledger is optional, sorted newest first, garbage dropped', () {
      final s = WalletSummary.fromJson({
        'creditLedger': [
          {'amountPaise': 100, 'createdAt': '2026-01-01T00:00:00Z'},
          {'amountPaise': 0, 'createdAt': '2026-01-02T00:00:00Z'},
          {'amountPaise': 'x', 'createdAt': '2026-01-02T00:00:00Z'},
          {'amountPaise': -50, 'createdAt': '2026-03-01T00:00:00Z'},
          'junk',
        ],
      });
      expect(s.credits.map((e) => e.paise), [-50, 100]);
      expect(WalletSummary.fromJson({}).credits, isEmpty);
      expect(WalletSummary.fromJson({}).creditRules.percent, 10);
      expect(WalletSummary.fromJson({}).creditRules.maxPaise, 3000);
      expect(WalletSummary.fromJson({'creditRules': {'percent': 15, 'maxPaise': 5000}}).creditRules.percent, 15);
    });

    test('past expiry is ignored', () {
      final s = WalletSummary.fromJson({
        'creditExpiry': {'paise': 3000, 'at': '2020-01-01T00:00:00Z'},
      });
      expect(s.creditExpiry, isNull);
    });
  });

  group('PrilaCreditsPage', () {
    testWidgets('tapping the Prila Credits card and the History pill opens the page', (t) async {
      _tall(t);
      await t.pumpWidget(_host(WalletSummary.empty));
      await _settle(t);
      expect(find.byType(PrilaCreditsPage), findsNothing);

      await t.tap(find.text('History'));
      await _settle(t);
      expect(find.byType(PrilaCreditsPage), findsOneWidget);
      expect(find.text('Available Prila Credits'), findsOneWidget);

      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _settle(t);
      expect(find.byType(PrilaCreditsPage), findsNothing);

      await t.tap(find.text('Prila Credits').first);
      await _settle(t);
      expect(find.byType(PrilaCreditsPage), findsOneWidget);
    });

    testWidgets('empty state: no images, no 10% text, View Coupons and Refer & Earn navigate', (t) async {
      _tall(t);
      await t.pumpWidget(_host(WalletSummary.empty, start: '/credits'));
      await _settle(t);
      expect(find.text('No credit activity yet'), findsOneWidget);
      expect(find.text('Referral rewards are added to your Coupons. Cashback and refunds will show up here.'), findsOneWidget);
      expect(find.text('Cashback & ride refunds appear here · Referral rewards are issued as Coupons'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(find.textContaining('Up to'), findsNothing);
      expect(find.byKey(const ValueKey('credits-expiry')), findsNothing);
      for (final label in ['View Coupons', 'Refer & Earn']) {
        expect(t.getSize(find.ancestor(of: find.text(label), matching: find.byType(PrilaButton))).height, greaterThanOrEqualTo(48));
      }

      await t.tap(find.text('View Coupons'));
      await _settle(t);
      expect(find.byKey(const ValueKey('coupons-stub')), findsOneWidget);
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _settle(t);

      await t.tap(find.text('Refer & Earn'));
      await _settle(t);
      expect(find.byType(CustomerReferralPage), findsOneWidget);
    });

    testWidgets('balance and note share one card; filters are one horizontal row of compact chips', (t) async {
      _tall(t);
      await t.pumpWidget(_host(WalletSummary.empty, start: '/credits'));
      await _settle(t);
      final label = t.getTopLeft(find.text('Available Prila Credits'));
      final note = t.getTopLeft(find.byKey(const ValueKey('credits-note')));
      final card = find.ancestor(of: find.byKey(const ValueKey('credits-note')), matching: find.byType(Container)).evaluate().map((e) => e.widget as Container);
      expect(card.any((c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).border != null), isTrue);
      expect(note.dy, greaterThan(label.dy));

      final all = t.getRect(find.text('All')), earned = t.getRect(find.text('Earned')), used = t.getRect(find.text('Used'));
      expect(earned.left, greaterThan(all.right));
      expect(used.left, greaterThan(earned.right));
      expect((all.center.dy - used.center.dy).abs(), lessThan(1));
      final chipH = t.getSize(find.ancestor(of: find.text('All'), matching: find.byType(Material)).first).height;
      expect(chipH, 36);

      final scheme = Theme.of(t.element(find.byType(PrilaCreditsPage))).colorScheme;
      final selected = t.widget<Material>(find.ancestor(of: find.text('All'), matching: find.byType(Material)).first);
      final other = t.widget<Material>(find.ancestor(of: find.text('Used'), matching: find.byType(Material)).first);
      expect(selected.color, scheme.primary);
      expect(other.color, isNot(scheme.primary));
      expect(t.widget<Text>(find.text('All')).style?.color, scheme.onPrimary);
    });

    testWidgets('populated: earned/used rows, expiry note, and All / Earned / Used filters', (t) async {
      _tall(t);
      await t.pumpWidget(_host(_populated(), start: '/credits'));
      await _settle(t);
      expect(find.byKey(const ValueKey('credits-balance')), findsOneWidget);
      expect(find.text('₹30'), findsWidgets);
      expect(find.byKey(const ValueKey('credits-expiry')), findsOneWidget);
      expect(find.text('+₹30'), findsOneWidget);
      expect(find.text('+₹5'), findsOneWidget);
      expect(find.text('-₹18'), findsOneWidget);
      expect(find.text('Referral reward'), findsOneWidget);
      expect(find.text('Ride discount applied'), findsOneWidget);
      expect(find.text('Cashback'), findsOneWidget);
      expect(find.textContaining('PRC4M81'), findsOneWidget);

      await t.tap(find.text('Earned'));
      await t.pumpAndSettle();
      expect(find.textContaining('+₹'), findsNWidgets(2));
      expect(find.text('-₹18'), findsNothing);

      await t.tap(find.text('Used'));
      await t.pumpAndSettle();
      expect(find.text('-₹18'), findsOneWidget);
      expect(find.textContaining('+₹'), findsNothing);

      await t.tap(find.text('All'));
      await t.pumpAndSettle();
      expect(find.textContaining('+₹'), findsNWidgets(2));
      expect(find.text('-₹18'), findsOneWidget);
    });

    testWidgets('Telugu renders without overflow', (t) async {
      _tall(t);
      final router = GoRouter(initialLocation: '/credits', routes: [GoRoute(path: '/credits', builder: (_, __) => const PrilaCreditsPage())]);
      await t.pumpWidget(ProviderScope(
        overrides: [walletSummaryProvider.overrideWith((ref) async => _populated())],
        child: MaterialApp.router(
          locale: const Locale('te'),
          theme: PrilaTheme.dark(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ));
      await _settle(t);
      expect(find.text('రిఫరల్ రివార్డ్'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
