import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';

Widget host(Widget child) => MaterialApp(theme: PrilaTheme.light(), home: Scaffold(body: Center(child: child)));

void main() {
  test('every vehicle SVG exists, is 64x64', () {
    for (final t in PrilaServiceType.values) {
      final f = File(t.asset);
      expect(f.existsSync(), isTrue, reason: t.asset);
      final svg = f.readAsStringSync();
      expect(svg, contains('viewBox="0 0 64 64"'));
    }
  });

  test('string types map to the enum; unknown types do not', () {
    expect(PrilaServiceType.tryParse('bike'), PrilaServiceType.bike);
    expect(PrilaServiceType.tryParse('logistics'), PrilaServiceType.logistics);
    expect(PrilaServiceType.tryParse('hoverboard'), isNull);
    expect(PrilaServiceType.tryParse(null), isNull);
  });

  testWidgets('renders the svg inside a tile of the requested size', (tester) async {
    await tester.pumpWidget(host(const PrilaVehicleIcon(type: PrilaServiceType.auto, boxSize: 52, iconSize: 34)));
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.getSize(find.byType(PrilaVehicleIcon)), const Size(52, 52));
  });

  testWidgets('an unknown service type shows a neutral tile, not a blank box', (tester) async {
    await tester.pumpWidget(host(PrilaVehicleIcon.fromString('hoverboard')));
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byType(Icon), findsOneWidget);
  });
}
