import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/domain/account_deleted_info.dart';
import 'package:customer/features/account/presentation/account_deleted_dialog.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/auth/data/sms_code_source.dart';
import 'package:customer/features/auth/presentation/otp_page.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'helpers/support_fakes.dart';

const _email = 'help@example.com';
final _en = lookupAppLocalizations(const Locale('en'));
final _te = lookupAppLocalizations(const Locale('te'));

/// Pumps a page with one button that opens the popup for [info].
Future<FakeLauncher> _pumpDialog(
  WidgetTester tester,
  AccountDeletedInfo info, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  bool canOpenMail = true,
  SupportConfig cfg = const SupportConfig(),
  bool reduceMotion = false,
  bool settle = true,
}) async {
  final launcher = FakeLauncher(canOpen: canOpenMail);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      externalLauncherProvider.overrideWithValue(launcher),
      supportConfigProvider.overrideWith(() => FixedSupportConfig(cfg)),
    ],
    child: MaterialApp(
      locale: locale,
      theme: brightness == Brightness.dark ? PrilaTheme.dark() : PrilaTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: reduceMotion), child: w!),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showAccountDeletedDialog(context, info, phone: '9876543210'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  if (settle) await tester.pumpAndSettle();
  return launcher;
}

class _NoStore implements SecureStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DeletedAuth extends AuthRepository {
  _DeletedAuth(this.error) : super(Dio(), _NoStore());
  final Object error;
  var verifies = 0;

  @override
  Future<String?> requestOtp(String phone) async => null;

  @override
  Future<bool> verifyOtp(String phone, String code) async {
    verifies++;
    throw error;
  }
}

class _NoSms implements SmsCodeSource {
  @override
  Future<String?> listen({required int digits}) => Future<String?>.value(null);
  @override
  Future<void> cancel() async {}
  @override
  Future<String?> appSignature() async => null;
}

ServerFailure _deleted({required bool canRestore}) => ServerFailure(
  'This account was deleted',
  code: 'ACCOUNT_DELETED',
  details: {'canRequestRestore': canRestore, 'restoreLimitReached': !canRestore, 'supportEmail': _email},
);

Future<_DeletedAuth> _pumpOtp(WidgetTester tester, Object error, {bool embedded = false}) async {
  final auth = _DeletedAuth(error);
  final router = GoRouter(
    initialLocation: '/otp',
    routes: [
      GoRoute(
        path: '/otp',
        builder: (_, _) => embedded
            ? Scaffold(body: OtpPage(phone: '9876543210', embedded: true, onChangeNumber: () {}))
            : const OtpPage(phone: '9876543210'),
      ),
      GoRoute(path: '/home', builder: (_, _) => const Scaffold(body: Text('HOME'))),
      GoRoute(path: '/profile-setup', builder: (_, _) => const Scaffold(body: Text('SETUP'))),
      GoRoute(path: '/login', builder: (_, _) => const Scaffold(body: Text('LOGIN'))),
    ],
  );
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      smsCodeSourceProvider.overrideWithValue(_NoSms()),
      homeWarmupProvider.overrideWithValue(() {}),
      externalLauncherProvider.overrideWithValue(FakeLauncher()),
      supportConfigProvider.overrideWith(() => FixedSupportConfig(const SupportConfig())),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: PrilaTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  ));
  await tester.pump();
  await tester.enterText(find.byType(TextField), '1234');
  await tester.pumpAndSettle();
  return auth;
}

void main() {
  setUp(() => AppEnv.debugOtpOverride = false);
  tearDown(() => AppEnv.debugOtpOverride = null);

  group('AccountDeletedInfo', () {
    test('parses the server payload; missing data assumes restore is still possible', () {
      final a = AccountDeletedInfo.fromJson({'canRequestRestore': false, 'restoreLimitReached': true, 'supportEmail': ' a@b.co '});
      expect(a.canRequestRestore, isFalse);
      expect(a.supportEmail, 'a@b.co');
      expect(AccountDeletedInfo.fromJson(null).canRequestRestore, isTrue);
      expect(AccountDeletedInfo.fromJson({'restoreLimitReached': true}).canRequestRestore, isFalse);
    });

    test('mailto has the fixed English subject (%20 spaces) and the phone in the body', () {
      final uri = accountRestoreMailto(_email, body: 'Phone: 98765');
      expect(uri.scheme, 'mailto');
      expect(uri.path, _email);
      expect(uri.query, contains('subject=Prila%20Account%20Restore%20Request'));
      expect(uri.queryParameters['subject'], kAccountRestoreEmailSubject);
      expect(uri.queryParameters['body'], 'Phone: 98765');
    });

    test('error_text maps ACCOUNT_DELETED for both OTP and generic fallbacks', () {
      final f = _deleted(canRestore: true);
      expect(otpErrorText(_en, f), _en.accountDeletedLoginError);
      expect(errorText(_en, f), _en.accountDeletedLoginError);
    });
  });

  group('popup: restore still possible', () {
    testWidgets('shows the restore copy, email row, Email support + Done; not dismissible', (tester) async {
      final launcher = await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: true, supportEmail: _email));
      expect(find.byKey(const ValueKey('account-deleted-restorable')), findsOneWidget);
      expect(find.text(_en.accountDeletedTitle), findsOneWidget);
      expect(find.text(_en.accountDeletedRestoreBody), findsOneWidget);
      expect(find.text(_email), findsOneWidget);
      expect(find.text(_en.accountDeletedEmailSupport), findsOneWidget);
      expect(find.text(_en.accountDeletedOk), findsNothing);

      // Barrier tap and system back do not close it.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      // Email support opens mailto with the subject; the dialog stays for Done.
      await tester.tap(find.byKey(const ValueKey('account-deleted-email-support')));
      await tester.pumpAndSettle();
      expect(launcher.opened, hasLength(1));
      final uri = launcher.opened.single;
      expect(uri.scheme, 'mailto');
      expect(uri.path, _email);
      expect(uri.queryParameters['subject'], 'Prila Account Restore Request');
      expect(uri.queryParameters['body'], contains('9876543210'));
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('account-deleted-done')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('no mail app: copies the address and says so (never fails silently)', (tester) async {
      String? clip;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clip = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

      final launcher = await _pumpDialog(
        tester,
        const AccountDeletedInfo(canRequestRestore: true, supportEmail: _email),
        canOpenMail: false,
      );
      await tester.tap(find.byKey(const ValueKey('account-deleted-email-support')));
      await tester.pumpAndSettle();
      expect(launcher.opened, isEmpty);
      expect(clip, _email);
      expect(find.byKey(const ValueKey('account-deleted-no-mail')), findsOneWidget);
      expect(find.text(_en.accountDeletedNoMailApp), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('copy button copies the support email', (tester) async {
      String? clip;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clip = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: true, supportEmail: _email));
      await tester.tap(find.byKey(const ValueKey('account-deleted-copy')));
      await tester.pumpAndSettle();
      expect(clip, _email);
      expect(find.text(_en.accountDeletedEmailCopied), findsOneWidget);
    });

    testWidgets('server sent no email: falls back to the cached support config', (tester) async {
      final launcher = await _pumpDialog(
        tester,
        const AccountDeletedInfo(canRequestRestore: true),
        cfg: const SupportConfig(email: 'cfg@example.com'),
      );
      expect(find.text('cfg@example.com'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-deleted-email-support')));
      await tester.pumpAndSettle();
      expect(launcher.opened.single.path, 'cfg@example.com');
    });

    testWidgets('Telugu + dark mode render the localized copy', (tester) async {
      await _pumpDialog(
        tester,
        const AccountDeletedInfo(canRequestRestore: true, supportEmail: _email),
        locale: const Locale('te'),
        brightness: Brightness.dark,
      );
      expect(find.text(_te.accountDeletedTitle), findsOneWidget);
      expect(find.text(_te.accountDeletedRestoreBody), findsOneWidget);
      expect(find.text(_te.accountDeletedEmailSupport), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('popup: permanently deleted', () {
    testWidgets('shows the permanent copy with only OK (no email action)', (tester) async {
      await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: false, supportEmail: _email));
      expect(find.byKey(const ValueKey('account-deleted-permanent')), findsOneWidget);
      expect(find.text(_en.accountPermanentlyDeletedTitle), findsOneWidget);
      expect(find.text(_en.accountPermanentlyDeletedBody), findsOneWidget);
      expect(find.byKey(const ValueKey('account-deleted-email-support')), findsNothing);
      expect(find.text(_email), findsNothing);
      await tester.tap(find.byKey(const ValueKey('account-deleted-ok')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Telugu permanent copy', (tester) async {
      await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: false), locale: const Locale('te'));
      expect(find.text(_te.accountPermanentlyDeletedTitle), findsOneWidget);
      expect(find.text(_te.accountDeletedOk), findsOneWidget);
    });
  });

  group('OTP verify returns ACCOUNT_DELETED', () {
    testWidgets('restorable: popup shown, stays off /home, inline fallback error', (tester) async {
      final auth = await _pumpOtp(tester, _deleted(canRestore: true));
      expect(auth.verifies, 1);
      expect(find.byKey(const ValueKey('account-deleted-restorable')), findsOneWidget);
      expect(find.text(_email), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-deleted-done')));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsNothing);
      expect(find.text('SETUP'), findsNothing);
      expect(find.text(_en.accountDeletedLoginError), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
    });

    testWidgets('permanent: popup with OK only', (tester) async {
      await _pumpOtp(tester, _deleted(canRestore: false));
      expect(find.byKey(const ValueKey('account-deleted-permanent')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-deleted-ok')));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsNothing);
      await tester.pump(const Duration(seconds: 61));
    });

    testWidgets('embedded OTP step (AuthShell) handles it the same way', (tester) async {
      await _pumpOtp(tester, _deleted(canRestore: true), embedded: true);
      expect(find.byKey(const ValueKey('account-deleted-restorable')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-deleted-done')));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsNothing);
      await tester.pump(const Duration(seconds: 61));
    });
  });

  group('motion', () {
    setUp(() => PrilaMotion.enabled = true);
    tearDown(() => PrilaMotion.enabled = false);

    double opacityOf(WidgetTester tester) {
      final fades = tester.widgetList<FadeTransition>(
        find.ancestor(of: find.byType(AlertDialog), matching: find.byType(FadeTransition)),
      );
      return fades.fold<double>(1, (o, f) => o * f.opacity.value);
    }

    testWidgets('enters with the shared 180 ms fade + 0.96 scale, exits in 150 ms', (tester) async {
      await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: false), settle: false);
      await tester.pump(); // route pushed
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(AlertDialog), findsOneWidget);
      final mid = opacityOf(tester);
      expect(mid, inExclusiveRange(0.0, 1.0)); // still fading in
      final scale = tester.widget<ScaleTransition>(
        find.ancestor(of: find.byType(AlertDialog), matching: find.byType(ScaleTransition)).first,
      );
      expect(scale.scale.value, inExclusiveRange(0.96, 1.0)); // still scaling up from 0.96
      await tester.pump(const Duration(milliseconds: 140));
      expect(opacityOf(tester), 1.0);
      expect(
        tester.widget<ScaleTransition>(find.ancestor(of: find.byType(AlertDialog), matching: find.byType(ScaleTransition)).first).scale.value,
        1.0,
      );

      await tester.tap(find.byKey(const ValueKey('account-deleted-ok')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      expect(find.byType(AlertDialog), findsOneWidget); // reversing
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('reduce-motion: appears fully on the first frame, no scale', (tester) async {
      await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: false), reduceMotion: true, settle: false);
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(opacityOf(tester), 1.0);
      expect(
        find.ancestor(of: find.byType(AlertDialog), matching: find.byType(ScaleTransition)),
        findsNothing,
      );
    });

    testWidgets('copied note grows in smoothly (AnimatedSize) and the icon swaps to a check', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _pumpDialog(tester, const AccountDeletedInfo(canRequestRestore: true, supportEmail: _email));
      // The dialog card (AlertDialog itself fills the screen with its centring Align).
      final card = find.descendant(of: find.byType(AlertDialog), matching: find.byType(Material)).first;
      final before = tester.getSize(card).height;
      await tester.tap(find.byKey(const ValueKey('account-deleted-copy')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = tester.getSize(card).height;
      await tester.pumpAndSettle();
      final after = tester.getSize(card).height;
      expect(after, greaterThan(before));
      expect(mid, inExclusiveRange(before, after)); // grew over time, not in one jump
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
    });
  });

  testWidgets('OTP: keyboard is dismissed before the deleted popup opens', (tester) async {
    await _pumpOtp(tester, _deleted(canRestore: true));
    expect(find.byKey(const ValueKey('account-deleted-restorable')), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.context?.widget, isNot(isA<EditableText>()));
    expect(tester.testTextInput.isVisible, isFalse);
    await tester.tap(find.byKey(const ValueKey('account-deleted-done')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 61));
  });
}
