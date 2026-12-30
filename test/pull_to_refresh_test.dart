import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/rides/presentation/ride_history_tab.dart';
import 'package:customer/features/wallet/coupons_page.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/prila_credits_page.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Bootstrap never resolves: no network in tests, and these screens only read it optionally.
class _HangingBootstrap extends BootstrapController {
  _HangingBootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) => Completer<void>().future;
}

Widget _app(Widget page, List<Override> overrides) {
  final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, _) => page)]);
  return ProviderScope(
    overrides: [
      bootstrapProvider.overrideWith((ref) => _HangingBootstrap(ref)),
      ...overrides,
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: PrilaTheme.light(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  );
}

/// Pulls down the scroll view the RefreshIndicator wraps and lets the refresh finish.
Future<void> _pull(WidgetTester t) async {
  final scroll = find
      .descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byType(Scrollable),
      )
      .first;
  await t.fling(scroll, const Offset(0, 400), 1500);
  await t.pump();
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 1));
}

Map<String, dynamic> _trip() => {
  'id': 'r1',
  'status': 'completed',
  'serviceType': 'bike',
  'pickup': {'name': 'Home', 'address': 'Home', 'lat': 17.0, 'lng': 78.0},
  'drop': {'name': 'Office', 'address': 'Office', 'lat': 17.1, 'lng': 78.1},
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Ride history pull-to-refresh', () {
    Future<int> run(
      WidgetTester t,
      FutureOr<List<Map<String, dynamic>>> Function() load,
    ) async {
      var calls = 0;
      await t.pumpWidget(
        _app(const Scaffold(body: RideHistoryTab()), [
          rideHistoryProvider.overrideWith((ref) async {
            calls++;
            return load();
          }),
        ]),
      );
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(calls, 1);
      await _pull(t);
      return calls;
    }

    testWidgets('list refetches', (t) async {
      expect(await run(t, () => [_trip()]), 2);
    });

    testWidgets('empty state can be pulled', (t) async {
      expect(await run(t, () => const []), 2);
    });

    testWidgets('error state can be pulled', (t) async {
      expect(await run(t, () => throw Exception('offline')), 2);
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('Prila Credits (wallet) pull refetches the summary', (t) async {
    var calls = 0;
    await t.pumpWidget(
      _app(const PrilaCreditsPage(), [
        walletSummaryProvider.overrideWith((ref) async {
          calls++;
          return WalletSummary.empty;
        }),
      ]),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(calls, 1);
    await _pull(t);
    expect(calls, 2);
  });

  testWidgets('Coupons pull refetches available coupons (empty list)', (t) async {
    var calls = 0;
    await t.pumpWidget(
      _app(const CouponsPage(), [
        walletSummaryProvider.overrideWith((ref) async => WalletSummary.empty),
        couponsEnabledProvider.overrideWithValue(true),
        availableCouponsProvider.overrideWith((ref) async {
          calls++;
          return const <CouponOffer>[];
        }),
      ]),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(calls, 1);
    await _pull(t);
    expect(calls, 2);
  });
}
