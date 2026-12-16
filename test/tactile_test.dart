import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
  theme: b == Brightness.light ? PrilaTheme.light() : PrilaTheme.dark(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  tearDown(() => PrilaMotion.enabled = false);

  for (final b in Brightness.values) {
    testWidgets('PrilaPressable scales to 0.97 on touch and still taps (${b.name})', (tester) async {
      PrilaMotion.enabled = true;
      var taps = 0;
      await tester.pumpWidget(_host(
        PrilaPressable(onTap: () => taps++, child: const SizedBox(width: 120, height: 60)),
        b: b,
      ));
      final scale = find.descendant(of: find.byType(PrilaPressable), matching: find.byType(AnimatedScale));
      expect(tester.widget<AnimatedScale>(scale).scale, 1);

      final g = await tester.startGesture(tester.getCenter(find.byType(PrilaPressable)));
      await tester.pump();
      expect(tester.widget<AnimatedScale>(scale).scale, 0.97);
      await g.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.widget<AnimatedScale>(scale).scale, 1);
      expect(taps, 1); // the scale never delays or swallows the tap
    });

    testWidgets('PrilaPulseDot paints a dot and animates (${b.name})', (tester) async {
      PrilaMotion.enabled = true;
      await tester.pumpWidget(_host(const PrilaPulseDot(), b: b));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PrilaPulseDot), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox()); // dispose the repeating controller
    });
  }

  testWidgets('PrilaAnimatedAmount rolls to the new fare and ends exactly on it', (tester) async {
    PrilaMotion.enabled = true;
    String fmt(int p) => '₹${(p / 100).toStringAsFixed(2)}';
    Widget at(int p) => _host(PrilaAnimatedAmount(paise: p, format: fmt));
    await tester.pumpWidget(at(5000));
    expect(find.text('₹50.00'), findsOneWidget); // first paint is instant
    await tester.pumpWidget(at(9000));
    await tester.pump(const Duration(milliseconds: 100));
    final mid = tester.widget<Text>(find.byType(Text)).data!;
    expect(mid, isNot('₹50.00'));
    expect(mid, isNot('₹90.00')); // mid-roll
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('₹90.00'), findsOneWidget);
    expect(tester.widget<Text>(find.byType(Text)).style!.fontFeatures, contains(const FontFeature.tabularFigures()));
  });

  testWidgets('PrilaAnimatedAmount never shows paise on mid-roll frames', (tester) async {
    PrilaMotion.enabled = true;
    String fmt(int p) => '₹${(p / 100).toStringAsFixed(2)}';
    await tester.pumpWidget(_host(PrilaAnimatedAmount(paise: 4900, format: fmt)));
    await tester.pumpWidget(_host(PrilaAnimatedAmount(paise: 2400, format: fmt)));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(tester.widget<Text>(find.byType(Text)).data!, endsWith('.00'));
    }
    await tester.pumpAndSettle();
    expect(find.text('₹24.00'), findsOneWidget);
  });

  testWidgets('with reduce-motion everything is instant and static', (tester) async {
    PrilaMotion.enabled = true;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: _host(const Column(children: [PrilaPulseDot(), PrilaAnimatedAmount(paise: 100, format: _fmt)])),
    ));
    expect(find.text('₹1.00'), findsOneWidget);
    await tester.pumpAndSettle(); // would hang if a loop were running
  });
}

String _fmt(int p) => '₹${(p / 100).toStringAsFixed(2)}';
