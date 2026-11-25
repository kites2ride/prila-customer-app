import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_bottom_nav.dart';
import 'package:customer/core/widgets/rotating_hint.dart';

BootstrapConfig cfgWithPromo(Map<String, dynamic> promo) => BootstrapConfig.fromJson({'promo': promo});

void main() {
  rotatingHintTests();
  group('home promo banner (server-driven)', () {
    test('valid https deep link and cta are kept', () {
      final c = cfgWithPromo({'enabled': true, 'title': 'Zero surge', 'body': 'Use code X', 'cta': 'Apply', 'deepLink': 'https://prila.in/offer'});
      expect(c.promoEnabled, isTrue);
      expect(c.promoCta, 'Apply');
      expect(c.promoAction?.value, 'https://prila.in/offer');
    });

    test('allowlisted in-app route is accepted', () {
      expect(cfgWithPromo({'deepLink': '/saved-places'}).promoAction?.value, '/saved-places');
    });

    test('unsafe or unknown links are dropped (banner then has no button)', () {
      for (final bad in ['http://prila.in', 'javascript:alert(1)', 'prila://admin', '/admin', 'https://u:p@evil.com', '', null, 5]) {
        expect(cfgWithPromo({'deepLink': bad}).promoAction, isNull, reason: '$bad');
      }
    });
  });

  for (final size in const [Size(320, 480), Size(390, 844), Size(768, 1024)]) {
    testWidgets('bottom nav: 4 tabs, selected styling, no overflow at 1.3x text ($size)', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var tapped = -1;
      await tester.pumpWidget(
        MaterialApp(
          theme: PrilaTheme.light(),
          builder: (c, child) => MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: child!),
          home: Scaffold(
            bottomNavigationBar: PrilaBottomNav(
              index: 1,
              onChanged: (i) => tapped = i,
              labels: const ['Home', 'Activity', 'Wallet', 'Account'],
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final l in ['Home', 'Activity', 'Wallet', 'Account']) {
        expect(find.text(l), findsOneWidget);
      }
      expect(tester.getSize(find.byType(PrilaBottomNav)).height, greaterThanOrEqualTo(66 + 14)); // capsule + its margin
      await tester.tap(find.text('Wallet'));
      expect(tapped, 2);
    });
  }
}

class _Host extends StatelessWidget {
  const _Host({required this.child, this.disableAnimations = false});
  final Widget child;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: PrilaTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Scaffold(body: Center(child: SizedBox(width: 240, child: child))),
        ),
      );
}

void rotatingHintTests() {
  const hints = ['Search Home...', 'Search Work...', 'Railway Station...', 'Bus Stand...'];

  testWidgets('rotating hint cycles through all five phrases and wraps around', (tester) async {
    await tester.pumpWidget(const _Host(child: RotatingHint(first: 'Where to?', hints: hints)));
    expect(find.text('Where to?'), findsOneWidget);
    for (final next in [...hints, 'Where to?']) {
      await tester.pump(const Duration(milliseconds: 2600));
      await tester.pump(const Duration(milliseconds: 450)); // 400ms slide/fade finishes
      expect(find.text(next), findsOneWidget, reason: next);
    }
    // Dispose cancels the periodic timer (the test would fail on a pending timer).
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rotating hint stays still when the OS asks to reduce motion', (tester) async {
    await tester.pumpWidget(const _Host(disableAnimations: true, child: RotatingHint(first: 'Where to?', hints: hints)));
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Where to?'), findsOneWidget);
    expect(find.text('Search Home...'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
