import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => ProviderScope(
      child: MaterialApp(
        theme: PrilaTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      ),
    );

void main() {
  testWidgets('Dark Mode and Language appear exactly once on AccountTab', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(Scaffold(body: AccountTab(onSelectTab: (_) {}))));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Dark Mode'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Profile, saved places & logout'), findsOneWidget);
    expect(find.textContaining('dark mode'), findsNothing);
  });

  testWidgets('SettingsPage has no Dark Mode or Language rows', (tester) async {
    await tester.pumpWidget(_host(const SettingsPage()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Dark Mode'), findsNothing);
    expect(find.text('Language'), findsNothing);
    expect(find.byType(Switch), findsNothing);
  });
}
