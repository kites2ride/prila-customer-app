import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/success_check.dart';
import 'package:customer/features/booking/presentation/coupon_sheet.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/presentation/rate_ride_page.dart';
import 'package:customer/l10n/app_localizations.dart';

Widget _app(
  Widget child, {
  Locale locale = const Locale('en'),
  bool reduceMotion = false,
}) => MaterialApp(
  theme: PrilaTheme.light(),
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  builder: (c, w) => MediaQuery(
    data: MediaQuery.of(c).copyWith(disableAnimations: reduceMotion),
    child: w!,
  ),
  home: Scaffold(body: Center(child: child)),
);

Color _bgOf(WidgetTester t) => t
    .widget<Material>(
      find
          .descendant(
            of: find.byType(PrilaButton),
            matching: find.byType(Material),
          )
          .first,
    )
    .color!;

class _Rides extends RideRepository {
  _Rides({this.fail = false}) : super(Dio());
  final bool fail;
  final gate = Completer<void>();
  var calls = 0;

  @override
  Future<Map<String, dynamic>> rate(
    String id,
    int rating,
    List<String> tags,
  ) async {
    calls++;
    await gate.future;
    if (fail) throw const NetworkFailure();
    return const {};
  }
}

void main() {
  final c = PrilaColors.light;

  group('PrilaButton motion', () {
    setUp(() => PrilaMotion.enabled = true);
    tearDown(() => PrilaMotion.enabled = false);

    testWidgets('enabled -> disabled colour eases instead of snapping', (
      t,
    ) async {
      Widget btn(bool on) =>
          _app(PrilaButton(label: 'Confirm', onPressed: on ? () {} : null));
      await t.pumpWidget(btn(true));
      expect(_bgOf(t), c.brandDark);

      await t.pumpWidget(btn(false));
      await t.pump(const Duration(milliseconds: 60));
      final mid = _bgOf(t);
      expect(mid, isNot(c.brandDark));
      expect(mid, isNot(c.bgSecondary));

      await t.pumpAndSettle();
      expect(_bgOf(t), c.bgSecondary);
    });

    testWidgets('label and spinner cross-fade when loading toggles', (t) async {
      Widget btn(bool loading) =>
          _app(PrilaButton(label: 'Apply', loading: loading, onPressed: () {}));
      await t.pumpWidget(btn(false));
      await t.pumpWidget(btn(true));
      await t.pump(const Duration(milliseconds: 90));
      // Mid-fade both are on screen.
      expect(find.text('Apply'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('Apply'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('reduce-motion: colour and loading change instantly', (
      t,
    ) async {
      Widget btn(bool on) => _app(
        PrilaButton(label: 'Go', loading: !on, onPressed: on ? () {} : null),
        reduceMotion: true,
      );
      await t.pumpWidget(btn(true));
      await t.pumpWidget(btn(false));
      await t.pump();
      expect(_bgOf(t), c.bgSecondary);
      expect(find.text('Go'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('taps are ignored while loading', (t) async {
      var taps = 0;
      await t.pumpWidget(
        _app(PrilaButton(label: 'Pay', loading: true, onPressed: () => taps++)),
      );
      await t.tap(find.byType(PrilaButton), warnIfMissed: false);
      expect(taps, 0);
    });
  });

  group('rate ride thank-you', () {
    Future<_Rides> pumpRate(
      WidgetTester t, {
      bool fail = false,
      Locale locale = const Locale('en'),
    }) async {
      final repo = _Rides(fail: fail);
      final router = GoRouter(
        initialLocation: '/rate',
        routes: [
          GoRoute(
            path: '/rate',
            builder: (_, _) => const RateRidePage(rideId: 'r1'),
          ),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('HOME')),
          ),
        ],
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [rideRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp.router(
            theme: PrilaTheme.light(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await t.pump();
      return repo;
    }

    testWidgets(
      'shows "Thanks for rating!" then goes home; double tap submits once',
      (t) async {
        final repo = await pumpRate(t);
        await t.tap(find.text('Submit rating'));
        await t.pump();
        await t.tap(find.byType(PrilaButton), warnIfMissed: false);
        await t.pump();
        expect(repo.calls, 1);

        repo.gate.complete();
        await t.pump();
        await t.pump();
        expect(find.text('Thanks for rating!'), findsOneWidget);
        expect(find.byType(SuccessCheck), findsOneWidget);
        expect(find.text('HOME'), findsNothing);

        await t.pump(rateThanksHold);
        await t.pumpAndSettle();
        expect(find.text('HOME'), findsOneWidget);
        expect(repo.calls, 1);
      },
    );

    testWidgets('failure keeps the form and re-enables submit', (t) async {
      final repo = await pumpRate(t, fail: true);
      await t.tap(find.text('Submit rating'));
      await t.pump();
      repo.gate.complete();
      await t.pump();
      await t.pump();
      expect(find.text('Thanks for rating!'), findsNothing);
      expect(find.text('Submit rating'), findsOneWidget);
      expect(find.text('HOME'), findsNothing);
      await t.pump(const Duration(seconds: 5)); // let the SnackBar go
    });

    testWidgets('thank-you is in Telugu', (t) async {
      final repo = await pumpRate(t, locale: const Locale('te'));
      await t.tap(find.text('రేటింగ్ సమర్పించండి'));
      repo.gate.complete();
      await t.pump();
      await t.pump();
      expect(find.text('రేటింగ్ ఇచ్చినందుకు ధన్యవాదాలు!'), findsOneWidget);
      await t.pump(rateThanksHold);
      await t.pumpAndSettle();
    });

    testWidgets('tapping a star pops it and settles back', (t) async {
      PrilaMotion.enabled = true;
      addTearDown(() => PrilaMotion.enabled = false);
      await pumpRate(t);
      await t.tap(find.byType(IconButton).at(2));
      await t.pump();
      await t.pump(const Duration(milliseconds: 90));
      final scale = t
          .widget<AnimatedScale>(find.byType(AnimatedScale).at(2))
          .scale;
      expect(scale, greaterThan(1));
      await t.pumpAndSettle();
      expect(
        t.widget<AnimatedScale>(find.byType(AnimatedScale).at(2)).scale,
        1,
      );
    });
  });

  testWidgets('coupon sheet: error line grows the sheet through AnimatedSize', (
    t,
  ) async {
    PrilaMotion.enabled = true;
    addTearDown(() => PrilaMotion.enabled = false);
    await t.pumpWidget(
      _app(
        CouponSheet(
          offers: const [],
          onApply: (_) async => const NetworkFailure(),
        ),
      ),
    );
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey('coupon-code-field')),
        matching: find.byType(AnimatedSize),
      ),
      findsOneWidget,
    );
    await t.enterText(find.byKey(const ValueKey('coupon-code-field')), 'BAD');
    await t.tap(find.byKey(const ValueKey('coupon-apply')));
    await t.pumpAndSettle();
    expect(find.byType(CouponSheet), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
