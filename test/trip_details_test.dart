import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/maps/geo.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/ride_history_tab.dart';
import 'package:customer/features/rides/presentation/trip_details_page.dart';
import 'package:customer/l10n/app_localizations.dart';

Map<String, dynamic> trip({String status = 'completed', Map<String, dynamic>? extra}) => {
      'id': 'r1',
      'status': status,
      'serviceType': 'bike',
      'fareTotalPaise': 4425,
      'paymentMethod': 'cash',
      'createdAt': '2026-09-10T02:29:00.000Z',
      'pickup': {'name': 'Hanamkonda Bus Stand', 'address': 'Bus Stand Rd, Hanamkonda', 'lat': 17.99, 'lng': 79.56},
      'drop': {'name': 'Kazipet Junction', 'address': 'Railway Station Rd, Kazipet very long address that must not overflow the row', 'lat': 17.97, 'lng': 79.51},
      'timeline': [
        {'at': '2026-09-10T02:33:00.000Z', 'to': 'in_progress'},
        {'at': '2026-09-10T02:47:00.000Z', 'to': 'completed'},
      ],
      'fare': {'baseFarePaise': 1500, 'distancePaise': 2000, 'timePaise': 0, 'discountPaise': 500, 'platformFeePaise': 1425},
      ...?extra,
    };

Widget host(Widget child, {Locale locale = const Locale('en')}) => ProviderScope(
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
  group('trip helpers', () {
    test('short place = first address segment, else the name', () {
      expect(shortPlace({'name': 'Pinned location', 'address': 'Nayeem Nagar, Hanamkonda, Telangana'}), 'Nayeem Nagar');
      expect(shortPlace({'name': 'Bus stand'}), 'Bus stand');
      expect(shortPlace(null), '');
      expect(fullPlace({'name': 'x', 'address': 'A, B'}), 'A, B');
      expect(fullPlace({'name': 'x', 'address': ' '}), 'x');
    });
    test('explicit startedAt / completedAt win over the timeline and differ', () {
      final t = trip(extra: {'startedAt': '2026-09-10T02:40:00.000Z', 'completedAt': '2026-09-10T02:55:00.000Z'});
      expect(tripDropAt(t)!.difference(tripPickupAt(t)!).inMinutes, 15);
    });
    test('fit zoom is tighter for short trips and stays in range', () {
      final city = Geo.fitZoom(LatLngBounds(southwest: const LatLng(17.95, 79.5), northeast: const LatLng(18.0, 79.6)));
      final street = Geo.fitZoom(LatLngBounds(southwest: const LatLng(17.990, 79.560), northeast: const LatLng(17.992, 79.562)));
      expect(street, greaterThan(city));
      expect(Geo.fitZoom(LatLngBounds(southwest: const LatLng(1, 1), northeast: const LatLng(1, 1))), 16);
      expect(city, inInclusiveRange(3, 17));
    });
    test('fares show two decimals and never go negative', () {
      expect(inr2(4425), '₹44.25');
      expect(inr2(0), '₹0.00');
      expect(inr2(null), '₹0.00');
      expect(inr2(-50), '₹0.00');
    });
    test('a cancelled ride is ₹0.00 whatever was quoted', () {
      expect(paidPaise(trip()), 4425);
      expect(paidPaise(trip(status: 'cancelled_by_rider')), 0);
      expect(paidPaise(trip(status: 'no_pilot_found')), 0);
      expect(paidPaise({'status': 'completed', 'fareTotalPaise': 'x'}), 0);
    });
    test('pickup / drop times come from the timeline', () {
      expect(tripPickupAt(trip()), isNotNull);
      expect(tripDropAt(trip())!.isAfter(tripPickupAt(trip())!), isTrue);
      expect(tripPickupAt({'timeline': 'oops'}), isNull);
      expect(tripDropAt(trip(extra: {'timeline': []})), isNull);
    });
    test('driver name and rating are optional and validated', () {
      expect(tripDriverName(trip()), isNull);
      expect(tripDriverName(trip(extra: {'pilot': {'name': ' Ravi '}})), 'Ravi');
      expect(tripRating(trip()), isNull);
      expect(tripRating(trip(extra: {'riderRating': 5})), 5);
      expect(tripRating(trip(extra: {'riderRating': 9})), isNull);
    });
    test('receipt lines only include what was priced', () {
      final kinds = fareLines(trip()['fare']).map((l) => l.kind).toList();
      expect(kinds, [FareLineKind.base, FareLineKind.distance, FareLineKind.discount, FareLineKind.platform]);
      expect(fareLines(null), isEmpty);
      expect(
        fareLines({'baseFarePaise': 5000, 'cancelDuesPaise': 2000}).map((l) => (l.kind, l.paise)).toList(),
        [(FareLineKind.base, 5000), (FareLineKind.cancelDues, 2000)],
      );
    });
  });

  for (final locale in const [Locale('en'), Locale('te')]) {
    testWidgets('trip row fits a narrow screen (${locale.languageCode}, 1.3x text)', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(
        Column(children: [
          TripRow(trip: trip(), serviceName: 'Bike Ride', onRebook: () {}),
          TripRow(trip: trip(status: 'cancelled_by_rider'), serviceName: 'Bike Ride', onRebook: () {}),
        ]),
        locale: locale,
      ));
      expect(tester.takeException(), isNull);
    });

    testWidgets('details page fits (${locale.languageCode}, 1.3x text)', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // No coordinates → placeholder instead of a native map (not available in tests).
      final t = trip(extra: {'pickup': {'name': 'A', 'address': 'A'}, 'drop': {'name': 'B', 'address': 'B'}});
      await tester.pumpWidget(host(TripDetailsPage(trip: t), locale: locale));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('row shows destination, fare and Rebook; cancelled shows ₹0.00 • Cancelled', (tester) async {
    var rebooked = false;
    await tester.pumpWidget(host(Column(children: [
      TripRow(trip: trip(), serviceName: 'Bike Ride', onRebook: () => rebooked = true),
      TripRow(trip: trip(status: 'cancelled_by_rider'), serviceName: 'Bike Ride', onRebook: () {}),
    ])));
    expect(find.text('Bus Stand Rd → Railway Station Rd'), findsNWidgets(2)); // first address segments
    expect(find.textContaining('₹44.25', findRichText: true), findsOneWidget);
    expect(find.textContaining('Completed', findRichText: true), findsOneWidget);
    expect(find.textContaining('Cancelled', findRichText: true), findsOneWidget);
    // Rebook only makes sense for a trip that happened: exactly one button, on the completed row.
    expect(find.text('Rebook'), findsOneWidget);
    await tester.tap(find.text('Rebook'));
    expect(rebooked, isTrue);
    expect(find.byIcon(LucideIcons.chevronRight), findsNWidgets(2)); // both rows open their details
  });

  testWidgets('cancelled trip: who cancelled, why, fee only when the server sends it; no receipt chips', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> show(Map<String, dynamic> extra, {String status = 'cancelled_by_rider', Locale? locale}) async {
      await tester.pumpWidget(host(
        TripDetailsPage(key: UniqueKey(), trip: trip(status: status, extra: {'pickup': {'address': 'A'}, 'drop': {'address': 'B'}, ...extra})),
        locale: locale ?? const Locale('en'),
      ));
      await tester.pumpAndSettle();
    }

    await show({'cancelReasonCode': 'LONG_WAIT_TIME', 'cancellationFeePaise': 2000});
    expect(find.text('You cancelled this ride'), findsOneWidget);
    expect(find.text('Reason: Expected a shorter wait time'), findsOneWidget);
    expect(find.text('Cancellation fee: ₹20.00'), findsOneWidget);
    expect(find.text('Receipt'), findsNothing);
    expect(find.text('Invoice'), findsNothing);

    await show({'cancelReasonCode': 'PLAN_CHANGED', 'cancellationFeePaise': 0});
    expect(find.text('No cancellation fee was charged'), findsOneWidget);

    // The server does not send the charged fee yet: say nothing rather than guess.
    await show({'cancelReasonCode': 'PLAN_CHANGED'}, status: 'cancelled_by_pilot');
    expect(find.text('Your pilot cancelled this ride'), findsOneWidget);
    expect(find.textContaining('fee'), findsNothing);
  });

  testWidgets('Telugu cancelled trip at 1.3x: help row can be scrolled fully into view', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(
      TripDetailsPage(trip: trip(status: 'cancelled_by_rider', extra: {'cancelReasonCode': 'OTHER', 'pickup': {'address': 'A'}, 'drop': {'address': 'B'}})),
      locale: const Locale('te'),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('ఈ రైడ్ గురించి సహాయం పొందండి'), 200);
    final box = tester.getRect(find.text('ఈ రైడ్ గురించి సహాయం పొందండి'));
    expect(box.bottom, lessThanOrEqualTo(640));
    expect(tester.takeException(), isNull);
  });

  testWidgets('details: receipt sheet, rating state, tip and help rows', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final t = trip(extra: {'pickup': {'name': 'A', 'address': 'Pickup street'}, 'drop': {'name': 'B', 'address': 'Drop street'}});
    await tester.pumpWidget(host(TripDetailsPage(trip: t)));
    await tester.pumpAndSettle();
    expect(find.text('Trip details'), findsOneWidget);
    expect(find.text('Bike'), findsOneWidget); // no driver name from the server → just the service
    // Placeholders hidden until the features exist: no tip row, no invoice pill.
    expect(find.text('No tip added'), findsNothing);
    expect(find.text('Add tip'), findsNothing);
    expect(find.text('Invoice'), findsNothing);
    expect(find.text('Receipt'), findsOneWidget);
    expect(find.text('No rating'), findsOneWidget);
    expect(find.text('Rate ride'), findsOneWidget);
    expect(find.text('Get help with this ride'), findsOneWidget);
    expect(find.text('Pickup street'), findsNWidgets(2)); // map placeholder summary + timeline
    expect(find.text('Map not available for this trip'), findsOneWidget);

    await tester.tap(find.text('Receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Fare breakdown'), findsOneWidget);
    expect(find.text('− ₹5.00'), findsOneWidget);
    expect(find.text('Total paid'), findsOneWidget);
  });

  testWidgets('details: rated trip and cancelled trip', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(TripDetailsPage(trip: trip(extra: {'riderRating': 4, 'pilot': {'name': 'Ravi'}, 'pickup': {'address': 'A'}, 'drop': {'address': 'B'}}))));
    await tester.pumpAndSettle();
    expect(find.text('Rated 4 ★'), findsOneWidget);
    expect(find.text('Rate ride'), findsNothing);
    expect(find.text('Bike with Ravi'), findsOneWidget);

    await tester.pumpWidget(host(TripDetailsPage(key: UniqueKey(), trip: trip(status: 'cancelled_by_rider', extra: {'pickup': {'address': 'A'}, 'drop': {'address': 'B'}}))));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);
    expect(find.text('No tip added'), findsNothing);
    expect(find.text('No rating'), findsNothing);
    expect(find.text('Get help with this ride'), findsOneWidget);
  });
}
