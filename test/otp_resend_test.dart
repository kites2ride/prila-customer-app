import 'dart:async';

import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/data/sms_code_source.dart';
import 'package:customer/features/auth/presentation/otp_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FakeAuth extends AuthRepository {
  _FakeAuth() : super(Dio(), _NoStore());

  var requests = 0;
  final verified = <String>[];

  /// Next `requestOtp` outcome: null = succeed, otherwise throw it.
  Object? failWith;

  /// When set, `requestOtp` waits for it (to test the in-flight guard).
  Completer<void>? gate;

  /// Next `verifyOtp` outcome: null = succeed (existing user), otherwise throw it.
  Object? verifyFails;

  @override
  Future<String?> requestOtp(String phone) async {
    requests++;
    await gate?.future;
    final f = failWith;
    if (f != null) throw f;
    return null;
  }

  @override
  Future<bool> verifyOtp(String phone, String code) async {
    verified.add(code);
    final f = verifyFails;
    if (f != null) throw f;
    return false;
  }
}

/// Stands in for the Android SMS auto-read: each `listen` waits on a fresh completer.
class _FakeSms implements SmsCodeSource {
  final listens = <Completer<String?>>[];
  var cancels = 0;

  /// Delivers an SMS code to the latest listener.
  void deliver(String code) => listens.last.complete(code);

  @override
  Future<String?> listen({required int digits}) {
    final c = Completer<String?>();
    listens.add(c);
    return c.future;
  }

  @override
  Future<void> cancel() async => cancels++;

  @override
  Future<String?> appSignature() async => 'AbCdEfGhIjK';
}

class _NoStore implements SecureStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Stand-in for the phone screen: shows the number it was given so "Change number" can be asserted.
class _LoginStub extends StatelessWidget {
  const _LoginStub({this.phone});
  final String? phone;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('LOGIN ${phone ?? ''}'));
}

late _FakeSms _sms;
late int _warmups;

Future<_FakeAuth> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  // true: OTP is pushed on top of the login screen (the real flow); false: it is the only screen.
  bool pushedFromLogin = false,
  double textScale = 1,
  String? debugCode,
  int codeLength = 4,
}) async {
  final auth = _FakeAuth()..otpLength = codeLength;
  _sms = _FakeSms();
  _warmups = 0;
  final router = GoRouter(
    initialLocation: pushedFromLogin ? '/login' : '/otp',
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, state) => _LoginStub(phone: (state.extra as Map<String, dynamic>?)?['phone'] as String?),
      ),
      GoRoute(path: '/otp', builder: (_, _) => OtpPage(phone: '9876543210', debugCode: debugCode)),
      GoRoute(path: '/home', builder: (_, _) => const Scaffold(body: Text('HOME'))),
      GoRoute(path: '/profile-setup', builder: (_, _) => const Scaffold(body: Text('SETUP'))),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        smsCodeSourceProvider.overrideWithValue(_sms),
        homeWarmupProvider.overrideWithValue(() => _warmups++),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        theme: brightness == Brightness.dark ? PrilaTheme.dark() : PrilaTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
      ),
    ),
  );
  await tester.pump();
  if (pushedFromLogin) {
    router.push('/otp');
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
  }
  return auth;
}

/// The single hidden input behind the digit cells.
Finder get _input => find.byType(TextField);

Finder _cell(int i) => find.byKey(ValueKey('otp-cell-$i'));

String _cellText(WidgetTester tester, int i) =>
    tester.widget<Text>(find.descendant(of: _cell(i), matching: find.byType(Text))).data!;

BoxDecoration _cellDeco(WidgetTester tester, int i) =>
    tester.widget<Container>(_cell(i)).decoration! as BoxDecoration;

Future<void> _type(WidgetTester tester, String digits) async {
  await tester.enterText(_input, digits);
  await tester.pump();
}

/// Lets the 30 s timer run out so no timer is left pending at teardown.
Future<void> _drain(WidgetTester tester) => tester.pump(const Duration(seconds: 61));

void main() {
  // Real-SMS path by default: empty boxes, the rider (or Android SMS autofill) supplies the code.
  setUp(() => AppEnv.debugOtpOverride = false);
  tearDown(() => AppEnv.debugOtpOverride = null);

  testWidgets('debug builds prefill only a code the server returned and do not auto-verify it', (tester) async {
    AppEnv.debugOtpOverride = true;
    final auth = await _pump(tester, debugCode: '4821');
    expect(_input, findsOneWidget);
    expect([for (var i = 0; i < 4; i++) _cellText(tester, i)].join(), '4821');
    expect(auth.verified, isEmpty);
    await _drain(tester);
  });

  testWidgets('debug builds never invent a code when the server sends none', (tester) async {
    AppEnv.debugOtpOverride = true;
    final auth = await _pump(tester);
    for (var i = 0; i < 4; i++) {
      expect(_cellText(tester, i), isEmpty);
    }
    expect(auth.verified, isEmpty);
    await _drain(tester);
  });

  group('30-second countdown', () {
    testWidgets('shows muted tabular "Resend code in 00:30" and counts down once a second', (tester) async {
      final auth = await _pump(tester);
      expect(find.text('Resend code in 00:30'), findsOneWidget);
      expect(find.text('Resend code'), findsNothing);

      final style = tester.widget<Text>(find.text('Resend code in 00:30')).style!;
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend code in 00:29'), findsOneWidget);
      await tester.pump(const Duration(seconds: 11));
      expect(find.text('Resend code in 00:18'), findsOneWidget);
      expect(auth.requests, 0);
      await _drain(tester);
    });

    testWidgets('at 00:00 the text becomes a >= 48dp Resend code button', (tester) async {
      await _pump(tester);
      await tester.pump(const Duration(seconds: 29));
      expect(find.text('Resend code'), findsNothing); // still locked at 00:01

      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Resend code in'), findsNothing);
      final button = find.widgetWithText(TextButton, 'Resend code');
      expect(button, findsOneWidget);
      expect(tester.widget<TextButton>(button).onPressed, isNotNull);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('leaving the screen cancels the timer (no pending timer, no setState after dispose)', (tester) async {
      await _pump(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox()); // OtpPage disposed; the test fails on a leaked Timer
      await tester.pump(const Duration(seconds: 40));
    });
  });

  group('Resend code', () {
    testWidgets('requests a new code, restarts the timer at 00:30 and confirms', (tester) async {
      final auth = await _pump(tester);
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();

      expect(auth.requests, 1);
      expect(find.text('Resend code in 00:30'), findsOneWidget);
      expect(find.text('Resend code'), findsNothing);
      expect(find.text('New code sent'), findsOneWidget);

      // The restarted countdown really runs again and unlocks a second resend after 30 s.
      await tester.pump(const Duration(seconds: 12));
      expect(find.text('Resend code in 00:18'), findsOneWidget);
      await tester.pump(const Duration(seconds: 18));
      expect(find.text('Resend code'), findsOneWidget);
    });

    testWidgets('clears stale digits and the previous error', (tester) async {
      final auth = await _pump(tester);
      auth.verifyFails = const ServerFailure('Invalid OTP');
      await _type(tester, '1234'); // auto-verifies, fails
      await tester.pump();
      expect(find.text('Invalid OTP'), findsOneWidget);

      await _type(tester, '12'); // stale half-typed digits
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Invalid OTP'), findsNothing);
      for (var i = 0; i < 4; i++) {
        expect(_cellText(tester, i), isEmpty);
      }
      await _drain(tester);
    });

    testWidgets('is guarded while a request is in flight (one tap = one SMS)', (tester) async {
      final auth = await _pump(tester);
      auth.gate = Completer<void>();
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();

      // In flight: the button is disabled, a second tap does nothing.
      expect(tester.widget<TextButton>(find.byType(TextButton).last).onPressed, isNull);
      await tester.tap(find.byType(TextButton).last, warnIfMissed: false);
      await tester.pump();
      expect(auth.requests, 1);

      auth.gate!.complete();
      await tester.pump();
      await tester.pump();
      expect(auth.requests, 1);
      await _drain(tester);
    });

    testWidgets('a failed resend shows an error and keeps Resend available (no cooldown)', (tester) async {
      final auth = await _pump(tester);
      auth.failWith = const ServerFailure('boom');
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(find.text("Couldn't send the OTP. Please try again in a moment."), findsOneWidget);
      expect(find.text('Resend code'), findsOneWidget);
    });

    testWidgets('HTTP 429 with Retry-After: shows the rate-limit message and restarts the cooldown from it', (
      tester,
    ) async {
      final auth = await _pump(tester);
      auth.failWith = const RateLimitFailure('slow down', code: 'RATE_LIMITED', retryAfter: Duration(seconds: 45));
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Too many OTP requests. Please wait and try again.'), findsOneWidget);
      expect(find.text('Resend code'), findsNothing);
      expect(find.text('Resend code in 00:45'), findsOneWidget);
      await tester.pump(const Duration(seconds: 45));
      expect(find.text('Resend code'), findsOneWidget);
    });

    testWidgets('OTP_COOLDOWN body details.retryAfterSec drives a live countdown', (tester) async {
      final mapped = mapDioError(
        DioException(
          requestOptions: RequestOptions(path: '/auth/otp/request'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/otp/request'),
            statusCode: 429,
            data: {
              'error': {
                'code': 'OTP_COOLDOWN',
                'message': 'Please wait 27s',
                'details': {'retryAfterSec': 27},
              },
            },
          ),
        ),
      );
      expect(mapped, isA<RateLimitFailure>());
      expect((mapped as RateLimitFailure).retryAfter, const Duration(seconds: 27));

      final auth = await _pump(tester);
      auth.failWith = mapped;
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Resend code in 00:27'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend code in 00:26'), findsOneWidget);
      await tester.pump(const Duration(seconds: 26));
      expect(find.widgetWithText(TextButton, 'Resend code'), findsOneWidget);
    });

    testWidgets('HTTP 429 without Retry-After falls back to the 30 s cooldown', (tester) async {
      final auth = await _pump(tester);
      auth.failWith = const RateLimitFailure('slow down');
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Resend code in 00:30'), findsOneWidget);
      await _drain(tester);
    });
  });

  group('Android SMS auto-read', () {
    testWidgets('starts listening on open; an SMS code fills the boxes and auto-verifies once', (tester) async {
      final auth = await _pump(tester);
      expect(_sms.listens, hasLength(1));
      _sms.deliver('5813');
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        expect(_cellText(tester, i), '5813'[i]);
      }
      await tester.pump();
      expect(auth.verified, ['5813']);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.text('HOME'), findsOneWidget);
      expect(_warmups, 1); // Home data warmed during the green pause
    });

    testWidgets('resend listens again; only the newest listener can fill the boxes', (tester) async {
      final auth = await _pump(tester);
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump();
      expect(_sms.listens, hasLength(2));
      _sms.listens.first.complete('1111'); // stale listener: ignored
      await tester.pump();
      expect(auth.verified, isEmpty);
      _sms.deliver('2222');
      await tester.pump();
      await tester.pump();
      expect(auth.verified, ['2222']);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await _drain(tester);
    });

    testWidgets('leaving the screen cancels the listener and ignores a late SMS', (tester) async {
      final auth = await _pump(tester);
      await tester.pumpWidget(const SizedBox());
      expect(_sms.cancels, greaterThanOrEqualTo(1));
      _sms.deliver('4321');
      await tester.pump();
      expect(auth.verified, isEmpty);
    });
  });

  group('autofill and auto-verify', () {
    testWidgets('boxes declare the oneTimeCode autofill hint', (tester) async {
      await _pump(tester);
      expect(find.byType(AutofillGroup), findsOneWidget);
      expect(tester.widget<TextField>(_input).autofillHints, contains(AutofillHints.oneTimeCode));
      await _drain(tester);
    });

    testWidgets('verifies as soon as the final digit is typed, and not before', (tester) async {
      final auth = await _pump(tester);
      await _type(tester, '123');
      expect(auth.verified, isEmpty);
      await tester.enterText(_input, '1234');
      await tester.pump();
      await tester.pump();
      expect(auth.verified, ['1234']);
      await tester.pump(const Duration(milliseconds: 400)); // success hand-off (green cells, keyboard down)
      await tester.pump();
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('a verified code locks the boxes and drops the keyboard before Home opens', (tester) async {
      await _pump(tester);
      await tester.enterText(_input, '1234');
      await tester.pump();
      await tester.pump();
      // Success state: still on the OTP screen, input locked, keyboard dismissed, no flash back to "Verify".
      expect(find.text('HOME'), findsNothing);
      expect(tester.widget<TextField>(_input).readOnly, isTrue);
      expect(FocusManager.instance.primaryFocus?.context?.widget is EditableText, isFalse);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('an SMS-autofilled / pasted full code fills every box and auto-verifies once', (tester) async {
      final auth = await _pump(tester);
      await tester.enterText(_input, '4821');
      await tester.pump();
      await tester.pump();
      expect(auth.verified, ['4821']);
      await tester.pump(const Duration(milliseconds: 400)); // success hand-off (green cells, keyboard down)
      await tester.pump();
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('a wrong code shows the error, empties the boxes and verifies again on the next full code', (
      tester,
    ) async {
      final auth = await _pump(tester);
      auth.verifyFails = const ServerFailure('Invalid OTP');
      await _type(tester, '1111');
      await tester.pump();
      expect(find.text('Invalid OTP'), findsOneWidget);
      expect(_cellText(tester, 0), isEmpty);
      for (var i = 0; i < 4; i++) {
        expect((_cellDeco(tester, i).border! as Border).top.width, 1.5); // error outline on all of them
      }

      auth.verifyFails = null;
      await _type(tester, '2222');
      await tester.pump();
      await tester.pump();
      expect(auth.verified, ['1111', '2222']);
      await tester.pump(const Duration(milliseconds: 400)); // success hand-off (green cells, keyboard down)
      await tester.pump();
      expect(find.text('HOME'), findsOneWidget);
    });
  });

    group('single hidden input + 4 cells', () {
    testWidgets('typing 4 digits fills all 4 cells and auto-verifies', (tester) async {
      final auth = await _pump(tester);
      expect(_cell(0), findsOneWidget);
      expect(tester.getSize(_cell(0)), const Size(56, 60));
      await _type(tester, '1234');
      for (var i = 0; i < 4; i++) {
        expect(_cellText(tester, i), '1234'[i]);
      }
      await tester.pump();
      expect(auth.verified, ['1234']);
      await tester.pump(const Duration(milliseconds: 400)); // let the success hand-off finish
    });

    testWidgets('no selection handles or caret: interactive selection and cursor are off, digits only', (
      tester,
    ) async {
      await _pump(tester);
      final field = tester.widget<TextField>(_input);
      expect(field.enableInteractiveSelection, isFalse);
      expect(field.showCursor, isFalse);
      expect(field.maxLength, 4);
      expect(field.keyboardType, TextInputType.number);
      await _type(tester, '12ab3');
      expect(_cellText(tester, 2), '3');
      await _drain(tester);
    });

    testWidgets('active cell has a 2dp primary border, idle 1dp divider border; error clears on edit', (
      tester,
    ) async {
      final auth = await _pump(tester);
      await tester.tap(_cell(0));
      await tester.pump();
      final ctx = tester.element(_cell(0));
      final theme = Theme.of(ctx);
      var b = _cellDeco(tester, 0).border! as Border;
      expect(b.top.width, 2);
      expect(b.top.color, theme.colorScheme.primary);
      b = _cellDeco(tester, 1).border! as Border;
      expect(b.top.width, 1);
      expect(b.top.color, theme.dividerColor);
      expect(_cellDeco(tester, 0).color, theme.cardColor);

      auth.verifyFails = const ServerFailure('Invalid OTP');
      await _type(tester, '1111');
      await tester.pump();
      b = _cellDeco(tester, 0).border! as Border;
      expect(b.top.color, theme.colorScheme.error);
      await _type(tester, '2');
      b = _cellDeco(tester, 0).border! as Border;
      expect(b.top.color, isNot(theme.colorScheme.error));
      expect(find.text('Invalid OTP'), findsNothing);
      await _drain(tester);
    });

    testWidgets('phone is shown as +91 98765 43210 with an inline Change button in the primary colour', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(find.text('Enter the code sent to'), findsOneWidget);
      final style = TextButtonTheme.of(tester.element(find.text('Change'))).style!;
      final primary = Theme.of(tester.element(find.text('Change'))).colorScheme.primary;
      expect(style.foregroundColor!.resolve({}), primary);
      expect(OtpPage.formatPhone('9876543210'), '+91 98765 43210');
      expect(OtpPage.formatPhone('+919876543210'), '+91 98765 43210');
      await _drain(tester);
    });
  });

  group('code length comes from the server', () {
    for (final (size, scale) in [(const Size(320, 640), 1.0), (const Size(360, 740), 1.3), (const Size(320, 640), 2.0)]) {
      testWidgets('six boxes fit in one row on ${size.width.toInt()} dp at text scale $scale', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await _pump(tester, textScale: scale, codeLength: 6); // an overflow fails the test
        expect(_cell(5), findsOneWidget);
        expect(_cell(6), findsNothing);
        expect(tester.getRect(_cell(0)).left, greaterThanOrEqualTo(0));
        expect(tester.getRect(_cell(5)).right, lessThanOrEqualTo(size.width));
        expect(tester.getTopLeft(_cell(5)).dy, tester.getTopLeft(_cell(0)).dy);
        expect(tester.getSize(_cell(0)).width, greaterThan(32));
        await _drain(tester);
      });
    }

    testWidgets('the default is four full-size boxes', (tester) async {
      await _pump(tester);
      expect(_cell(3), findsOneWidget);
      expect(_cell(4), findsNothing);
      expect(tester.getSize(_cell(0)).width, 56);
      await _drain(tester);
    });

    testWidgets('a server on 6 digits gets six boxes and verifies on the 6th, not the 4th', (tester) async {
      final auth = await _pump(tester, codeLength: 6);
      await _type(tester, '1234');
      expect(auth.verified, isEmpty);
      await _type(tester, '123456');
      await tester.pump();
      expect(auth.verified, ['123456']);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    });

    test('requestOtp reads codeLength; an older server without it means 4', () async {
      for (final (sent, expected) in [(4, 4), (6, 6), (null, 4), (99, 4), ('6', 4)]) {
        final dio = Dio()..interceptors.add(InterceptorsWrapper(onRequest: (o, h) => h.resolve(
          Response(requestOptions: o, statusCode: 200, data: <String, dynamic>{'sent': true, 'codeLength': ?sent}),
        )));
        final repo = AuthRepository(dio, _NoStore());
        await repo.requestOtp('9876543210');
        expect(repo.otpLength, expected, reason: '$sent');
      }
    });
  });

  group('Change number', () {
    testWidgets('goes back to the still-filled phone screen when pushed from login', (tester) async {
      await _pump(tester, pushedFromLogin: true);
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.byType(OtpPage), findsNothing);
      expect(find.textContaining('LOGIN'), findsOneWidget);
    });

    testWidgets('without a back stack it opens login with the number preserved', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.text('LOGIN 9876543210'), findsOneWidget);
    });
  });

  group('English and Telugu, light and dark', () {
    for (final dark in [false, true]) {
      testWidgets('Telugu ${dark ? 'dark' : 'light'}: countdown, resend and change number', (tester) async {
        await _pump(tester, locale: const Locale('te'), brightness: dark ? Brightness.dark : Brightness.light);
        expect(find.text('00:30 లో కోడ్ మళ్లీ పంపండి'), findsOneWidget);
        expect(find.text('మార్చండి'), findsOneWidget);
        await tester.pump(const Duration(seconds: 30));
        expect(find.text('కోడ్ మళ్లీ పంపండి'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('English ${dark ? 'dark' : 'light'} at 2x text scale does not overflow', (tester) async {
        await _pump(tester, brightness: dark ? Brightness.dark : Brightness.light, textScale: 2);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 30));
        expect(find.text('Resend code'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
