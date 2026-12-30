import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/data/phone_hint_source.dart';
import 'package:customer/features/auth/presentation/phone_login_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHint implements PhoneHintSource {
  _FakeHint(this.result);
  final String? result;
  var calls = 0;

  @override
  Future<String?> request() async {
    calls++;
    return result;
  }
}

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

Widget _host(_FakeHint hint, _FakeAuth auth) => ProviderScope(
      overrides: [
        phoneHintSourceProvider.overrideWithValue(hint),
        authRepositoryProvider.overrideWithValue(auth),
      ],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const PhoneLoginPage(),
      ),
    );

InkWell _next(WidgetTester tester) =>
    tester.widget<InkWell>(find.ancestor(of: find.text('Next'), matching: find.byType(InkWell)).first);

String _field(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  group('normalizeIndianMobile', () {
    test('accepts common hint formats', () {
      expect(normalizeIndianMobile('+91 96031 54199'), '9603154199');
      expect(normalizeIndianMobile('+919603154199'), '9603154199');
      expect(normalizeIndianMobile('919603154199'), '9603154199');
      expect(normalizeIndianMobile('096031 54199'), '9603154199');
      expect(normalizeIndianMobile('(960) 315-4199'), '9603154199');
    });
    test('rejects landlines, foreign and junk', () {
      expect(normalizeIndianMobile(null), isNull);
      expect(normalizeIndianMobile(''), isNull);
      expect(normalizeIndianMobile('040 2345 6789'), isNull);
      expect(normalizeIndianMobile('+1 415 555 0100'), isNull);
      expect(normalizeIndianMobile('5603154199'), isNull);
      expect(normalizeIndianMobile('960315419'), isNull);
    });
  });

  Future<(_FakeHint, _FakeAuth)> pump(WidgetTester tester, String? result) async {
    final hint = _FakeHint(result);
    final auth = _FakeAuth();
    await tester.pumpWidget(_host(hint, auth));
    await tester.pump();
    await tester.pump();
    return (hint, auth);
  }

  testWidgets('+91 hint fills the field, enables Next, does not submit', (tester) async {
    final (hint, auth) = await pump(tester, '+91 96031 54199');
    expect(_field(tester), '9603154199');
    final sel = tester.widget<TextField>(find.byType(TextField)).controller!.selection;
    expect(sel.baseOffset, 10);
    expect(_next(tester).onTap, isNotNull);
    expect(auth.requests, 0);
    expect(hint.calls, 1);
  });

  testWidgets('leading-0 hint is normalised', (tester) async {
    await pump(tester, '096031 54199');
    expect(_field(tester), '9603154199');
  });

  testWidgets('landline hint is ignored', (tester) async {
    await pump(tester, '040 2345 6789');
    expect(_field(tester), isEmpty);
    expect(_next(tester).onTap, isNull);
  });

  testWidgets('cancel leaves the field empty and the sheet is never offered again', (tester) async {
    final (hint, _) = await pump(tester, null);
    expect(_field(tester), isEmpty);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(hint.calls, 1);
  });

  testWidgets('after a pick, clearing and tapping does not ask again', (tester) async {
    final (hint, _) = await pump(tester, '+919603154199');
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(hint.calls, 1);
  });
}
