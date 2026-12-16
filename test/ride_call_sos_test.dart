import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/pilot_info_card.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
      theme: PrilaTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: Center(child: child)),
    );

const _pilot = {'name': 'Ravi Kumar', 'vehicleType': 'bike', 'vehicleNumber': 'TS09AB1234'};

void main() {
  testWidgets('pilot card shows a >=48dp Call button only when onCall is given', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(PilotInfoCard(pilot: _pilot, onCall: () => calls++)));
    final call = find.byTooltip('Call Captain');
    expect(call, findsOneWidget);
    final size = tester.getSize(find.descendant(of: call, matching: find.byType(InkWell)));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(call);
    expect(calls, 1);

    await tester.pumpWidget(_host(const PilotInfoCard(pilot: _pilot)));
    expect(find.byTooltip('Call Captain'), findsNothing);
  });

  testWidgets('SOS button is >=48dp and fires', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(SosButton(onPressed: () => taps++)));
    final size = tester.getSize(find.byType(SosButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(find.text('SOS'));
    expect(taps, 1);
  });
}
