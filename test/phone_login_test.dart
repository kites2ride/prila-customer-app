import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/l10n/app_localizations.dart';


Widget host({ThemeData? theme, Locale locale = const Locale('en')}) => ProviderScope(
      child: MaterialApp(
        theme: theme ?? PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const PhoneLoginPage(),
      ),
    );

void main() {
  for (final size in const [Size(320, 568), Size(390, 844)]) {
    for (final locale in const [Locale('en'), Locale('te')]) {
      testWidgets('renders without overflow at $size ($locale)', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(host(locale: locale));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Next is disabled until 10 digits are entered; only digits accepted', (tester) async {
    await tester.pumpWidget(host());
    await tester.pump();
    InkWell next() => tester.widget<InkWell>(find.ancestor(of: find.text('Next'), matching: find.byType(InkWell)).first);
    expect(next().onTap, isNull);
    await tester.enterText(find.byType(TextField), '98a76543');
    await tester.pump();
    expect(find.text('9876543'), findsOneWidget);
    expect(next().onTap, isNull);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.pump();
    expect(next().onTap, isNotNull);
  });

  testWidgets('dark mode renders', (tester) async {
    await tester.pumpWidget(host(theme: PrilaTheme.dark()));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
