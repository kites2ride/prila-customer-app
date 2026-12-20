import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/safety/data/ride_pin_repository.dart';
import 'package:customer/features/safety/presentation/refresh_pin_button.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo extends RidePinRepository {
  _FakeRepo() : super(Dio());
  var pin = '4821';
  var fail = false;
  var calls = 0;
  @override
  Future<String> fetch() async => pin;
  @override
  Future<String> regenerate() async {
    calls++;
    if (fail) throw Exception('x');
    pin = '7395';
    return pin;
  }
}

Widget _host(_FakeRepo repo, Widget child, {Locale locale = const Locale('en')}) => ProviderScope(
      overrides: [ridePinRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    );

void main() {
  testWidgets('Settings card shows the PIN; Refresh PIN confirms, then shows the new PIN and a snackbar', (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(_host(repo, const RidePinSettingsCard()));
    await tester.pumpAndSettle();
    expect(find.text('4821'), findsOneWidget);

    await tester.tap(find.text('Refresh PIN'));
    await tester.pumpAndSettle();
    expect(repo.calls, 0); // nothing until confirmed
    await tester.tap(find.widgetWithText(TextButton, 'Refresh PIN'));
    await tester.pumpAndSettle();

    expect(repo.calls, 1);
    expect(find.text('7395'), findsOneWidget);
    expect(find.text('Ride PIN updated'), findsOneWidget);
  });

  testWidgets('cancel in the dialog does not call the server', (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(_host(repo, RefreshPinButton(onUpdated: (_) {})));
    await tester.tap(find.text('Refresh PIN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
  });

  testWidgets('failure shows an error snackbar and re-enables the button', (tester) async {
    final repo = _FakeRepo()..fail = true;
    String? updated;
    await tester.pumpWidget(_host(repo, RefreshPinButton(onUpdated: (p) => updated = p)));
    await tester.tap(find.text('Refresh PIN'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Refresh PIN'));
    await tester.pumpAndSettle();
    expect(updated, isNull);
    expect(find.textContaining("Couldn't update"), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNotNull);
  });

  testWidgets('Telugu strings render', (tester) async {
    await tester.pumpWidget(_host(_FakeRepo(), RefreshPinButton(onUpdated: (_) {}), locale: const Locale('te')));
    await tester.pumpAndSettle();
    expect(find.text('PIN రిఫ్రెష్ చేయండి'), findsOneWidget);
  });
}
