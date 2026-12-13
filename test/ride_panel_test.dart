import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/widgets/searching_widgets.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/l10n/app_localizations.dart';

Widget host(
  Widget panel, {
  Locale locale = const Locale('en'),
  Brightness b = Brightness.light,
}) => MaterialApp(
  theme: b == Brightness.light ? PrilaTheme.light() : PrilaTheme.dark(),
  locale: locale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  builder: (c, w) => MediaQuery.withClampedTextScaling(
    minScaleFactor: 1.3,
    maxScaleFactor: 1.3,
    child: w!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: panel)),
);

RidePanel panel({bool searching = false, bool pilot = false}) => RidePanel(
  statusLabel: searching ? 'Finding a pilot…' : 'Pilot is on the way',
  etaText: pilot ? '4 min' : null,
  isSearching: searching,
  reassigned: false,
  otp: pilot ? '4821' : null,
  fare: const {'totalPaise': 3700},
  fareText: '₹37',
  payAt: null,
  shakti: false,
  pilot: pilot
      ? {
          'name': 'Ravi Kumar Reddy Gopalakrishna',
          'vehicleType': 'bike',
          'vehicleNumber': 'TS02AB1234',
          'rating': 4.8,
        }
      : null,
  pickup: 'Very long pickup address name that should wrap onto two lines at most, Huzurabad',
  drop: 'Huzurabad Municipality Office, Warangal Road, Huzurabad',
  actions: const [SizedBox(height: 54)],
);

void main() {
  for (final locale in const [Locale('en'), Locale('te')]) {
    for (final size in const [
      Size(320, 640),
      Size(390, 844),
      Size(768, 1024),
    ]) {
      for (final (name, p) in [
        ('searching', panel(searching: true)),
        ('assigned', panel(pilot: true)),
      ]) {
        testWidgets(
          'ride panel $name renders without overflow (${locale.languageCode}, $size, 1.3x text)',
          (t) async {
            t.view.physicalSize = size;
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            await t.pumpWidget(host(p, locale: locale));
            await t.pump(const Duration(milliseconds: 300));
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('ride panel renders in dark mode', (t) async {
    await t.pumpWidget(host(panel(pilot: true), b: Brightness.dark));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.text('4821'), findsOneWidget);
  });

  testWidgets(
    'screen reader gets one label each for OTP, route and fare (digits spoken separately)',
    (t) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(host(panel(pilot: true)));
      await t.pump();
      expect(find.bySemanticsLabel(RegExp(r'4 8 2 1')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'Huzurabad Municipality Office.*')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'Fare: ₹37')), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets('reduced motion: progress bar is static (no endless animation)', (
    t,
  ) async {
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: host(panel(searching: true)),
      ),
    );
    await t.pump();
    expect(find.byType(PrilaSweepBar), findsOneWidget);
    // Static: no AnimatedBuilder driving the bar under reduce-motion.
    expect(
      find.descendant(
        of: find.byType(PrilaSweepBar),
        matching: find.byType(AnimatedBuilder),
      ),
      findsNothing,
    );
    // pumpAndSettle would time out if something kept animating.
    await t.pumpAndSettle();
  });
}
