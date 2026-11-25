import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';

void main() {
  const sizes = <String, Size>{
    'small phone': Size(320, 480),
    'phone': Size(390, 844),
    'phone landscape': Size(844, 390),
    'tablet portrait': Size(768, 1024),
    'tablet landscape': Size(1180, 820),
  };

  for (final e in sizes.entries) {
    testWidgets('PrilaFormLayout does not overflow on ${e.key} with 1.3x text', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: PrilaTheme.light(),
          builder: (c, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.3,
            maxScaleFactor: 1.3,
            child: child!,
          ),
          home: Scaffold(
            body: PrilaFormLayout(
              bottom: PrilaButton(label: 'Continue', onPressed: () {}),
              children: [
                for (var i = 0; i < 12; i++) Text('Line $i of some long form content that wraps around'),
                const TextField(),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Continue'), findsOneWidget);
    });
  }
}
