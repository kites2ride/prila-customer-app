import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/presentation/auth_shell.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuth extends AuthRepository {
  _FakeAuth() : super(Dio(), _NoStore());
  var requests = 0;

  @override
  Future<String?> requestOtp(String phone) async {
    requests++;
    return null;
  }
}

class _NoStore implements SecureStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Widget _host({
  required _FakeAuth auth,
  ThemeData? theme,
  Locale locale = const Locale('en'),
  bool noAnimations = false,
  double keyboard = 0,
}) =>
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
      child: MaterialApp(
        theme: theme ?? PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: noAnimations, viewInsets: EdgeInsets.only(bottom: keyboard)),
          child: child!,
        ),
        home: const PhoneLoginPage(),
      ),
    );

Future<void> _toOtp(WidgetTester tester, Locale locale) async {
  await tester.pump(const Duration(milliseconds: 1200)); // entrance
  await tester.enterText(find.byType(TextField), '9876543210');
  await tester.pump();
  await tester.tap(find.text(lookupAppLocalizations(locale).next));
  await tester.pump(); // requestOtp resolves
  await tester.pump(const Duration(milliseconds: 600)); // step + header morph
}

void main() {
  for (final size in const [Size(320, 568), Size(390, 844)]) {
    for (final locale in const [Locale('en'), Locale('te')]) {
      for (final dark in const [false, true]) {
        for (final keyboard in const [0.0, 280.0]) {
          testWidgets('phone → OTP → back in place, no overflow ($size $locale dark=$dark kb=$keyboard)', (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final auth = _FakeAuth();
            await tester.pumpWidget(_host(
              auth: auth,
              locale: locale,
              theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
              keyboard: keyboard,
            ));
            await _toOtp(tester, locale);
            expect(auth.requests, 1);
            expect(find.byKey(const ValueKey('otp-phone')), findsOneWidget);
            expect(find.byType(TextField), findsOneWidget); // OTP boxes' hidden field only
            expect(tester.takeException(), isNull);

            // Back (header arrow) returns to the phone step with the number still filled.
            await tester.tap(find.byTooltip(MaterialLocalizations.of(tester.element(find.byType(Scaffold).first)).backButtonTooltip));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 600));
            expect(find.byKey(const ValueKey('otp-phone')), findsNothing);
            expect(find.text('9876543210'), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }

  testWidgets('disableAnimations: steps switch instantly, content fully visible on the first frame', (tester) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(_host(auth: auth, noAnimations: true));
    await tester.pump();
    final fade = tester.widgetList<FadeTransition>(find.descendant(of: find.byType(AuthShell), matching: find.byType(FadeTransition))).where((f) => f.opacity.value < 1);
    expect(fade, isEmpty);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('otp-phone')), findsOneWidget);
    expect(find.text('Next'), findsNothing); // the old step is gone, not cross-fading
  });
}
