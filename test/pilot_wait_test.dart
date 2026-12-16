import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/pilot_wait_strip.dart';
import 'package:customer/features/rides/presentation/ride_complete_view.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/l10n/app_localizations.dart';

final _t0 = DateTime.utc(2026, 1, 1, 10, 0, 0);

Widget host(Widget w, {Locale l = const Locale('en'), bool dark = false}) =>
    MaterialApp(
      theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
      locale: l,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: SingleChildScrollView(child: w)),
    );

Map<String, dynamic> ride({
  String status = 'pilot_arrived',
  Object? arrivedAt = '2026-01-01T10:00:00Z',
  Map<String, dynamic> extra = const {},
}) => {'status': status, 'arrivedAt': arrivedAt, ...extra};

Widget strip(
  Map<String, dynamic> r,
  int secs, {
  Locale l = const Locale('en'),
  bool dark = false,
}) => host(
  PilotWaitStrip(
    ride: r,
    now: () => _t0.add(Duration(seconds: secs)),
  ),
  l: l,
  dark: dark,
);

void main() {
  testWidgets('free grace countdown (defaults 180s, Rs 1/min)', (t) async {
    await t.pumpWidget(strip(ride(), 60));
    expect(
      find.text('Pilot is waiting · Free wait ends in 02:00 (₹1/min after)'),
      findsOneWidget,
    );
  });

  testWidgets('active waiting charge after grace, custom rate', (t) async {
    await t.pumpWidget(
      strip(
        ride(extra: {'freeWaitSeconds': 120, 'waitingPerMinutePaise': 250}),
        185,
      ),
    );
    expect(
      find.text('Waiting charge active · 01:05 (₹2.50/min added to fare)'),
      findsOneWidget,
    );
  });

  testWidgets('boundary: exactly at free end is charging 00:00', (t) async {
    await t.pumpWidget(strip(ride(), 180));
    expect(
      find.textContaining('Waiting charge active · 00:00'),
      findsOneWidget,
    );
  });

  testWidgets('falls back to the timeline when arrivedAt is missing', (
    t,
  ) async {
    await t.pumpWidget(
      strip(
        ride(
          arrivedAt: null,
          extra: {
            'timeline': [
              {'to': 'pilot_arrived', 'at': '2026-01-01T10:00:00Z'},
            ],
          },
        ),
        30,
      ),
    );
    expect(find.textContaining('Free wait ends in 02:30'), findsOneWidget);
  });

  testWidgets('no banner when not pilot_arrived or no timestamp', (t) async {
    await t.pumpWidget(strip(ride(status: 'pilot_arriving'), 60));
    expect(find.byType(Text), findsNothing);
    await t.pumpWidget(strip(ride(arrivedAt: null), 60));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('ticks every second and disposes its timer', (t) async {
    var now = _t0;
    await t.pumpWidget(host(PilotWaitStrip(ride: ride(), now: () => now)));
    expect(find.textContaining('Free wait ends in 03:00'), findsOneWidget);
    now = _t0.add(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Free wait ends in 02:59'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2)); // no pending-timer failure
  });

  for (final dark in [false, true]) {
    for (final l in const [Locale('en'), Locale('te')]) {
      testWidgets('renders both states (${l.languageCode}, dark=$dark)', (
        t,
      ) async {
        await t.pumpWidget(strip(ride(), 10, l: l, dark: dark));
        expect(find.byType(PilotWaitStrip), findsOneWidget);
        expect(find.byType(Text), findsOneWidget);
        await t.pumpWidget(strip(ride(), 300, l: l, dark: dark));
        expect(find.byType(Text), findsOneWidget);
      });
    }
  }

  testWidgets('shows inside the RidePanel', (t) async {
    await t.pumpWidget(
      host(
        RidePanel(
          statusLabel: 'Pilot arrived',
          etaText: null,
          isSearching: false,
          reassigned: false,
          otp: null,
          fare: const {'totalPaise': 3700},
          fareText: '₹37',
          payAt: null,
          shakti: false,
          pilot: null,
          pickup: 'A',
          drop: 'B',
          actions: const [],
          waitStrip: PilotWaitStrip(ride: ride(), now: () => _t0),
        ),
      ),
    );
    expect(find.textContaining('Free wait ends in 03:00'), findsOneWidget);
  });

  group('receipt Waiting row', () {
    test('fareLines includes waiting only when > 0', () {
      expect(
        fareLines({'baseFarePaise': 2000, 'waitingPaise': 300})
            .map((l) => l.kind),
        contains(FareLineKind.waiting),
      );
      for (final f in [
        {'baseFarePaise': 2000, 'waitingPaise': 0},
        {'baseFarePaise': 2000},
      ]) {
        expect(
          fareLines(f).map((l) => l.kind),
          isNot(contains(FareLineKind.waiting)),
        );
      }
    });

    Widget complete(int waiting) => MaterialApp(
      theme: PrilaTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: RideCompleteView(
        ride: {
          'status': 'completed',
          'fareTotalPaise': 2300,
          'fare': {
            'baseFarePaise': 2000,
            if (waiting > 0) 'waitingPaise': waiting,
            'totalPaise': 2300,
          },
        },
        onRate: null,
        onDone: () {},
      ),
    );

    testWidgets('complete view shows Waiting row and the server total', (
      t,
    ) async {
      await t.pumpWidget(complete(300));
      expect(find.text('Waiting'), findsOneWidget);
      expect(find.text('₹3.00'), findsOneWidget);
      // Server total (2300), not a client sum.
      expect(find.text('₹23.00'), findsWidgets);
    });

    testWidgets('complete view hides Waiting at 0', (t) async {
      await t.pumpWidget(complete(0));
      expect(find.text('Waiting'), findsNothing);
    });
  });
}
