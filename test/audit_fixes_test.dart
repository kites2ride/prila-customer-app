import 'dart:async';
import 'dart:io';

import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/features/account/domain/account_deleted_info.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/account/presentation/account_actions.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/account/presentation/settings_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/gates/presentation/update_page.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/push/customer_notification_service.dart';
import 'package:customer/features/push/push_navigation.dart';
import 'package:customer/features/student/data/student_repository.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/wallet/coupons_page.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/support_fakes.dart';

class _Mem extends SecureStore {
  final m = <String, String>{};
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> delete(String key) async => m.remove(key);
}

class _FakeAuth extends AuthRepository {
  _FakeAuth() : super(Dio(), _Mem());
  var logouts = 0;
  final gate = Completer<void>();
  @override
  Future<void> logout() async {
    logouts++;
    await gate.future;
  }
}

class _FakeSupport extends SupportRepository {
  _FakeSupport() : super(Dio());
  var deletes = 0;
  final gate = Completer<void>();
  @override
  Future<AccountDeletedInfo> deleteAccount() async {
    deletes++;
    await gate.future;
    return const AccountDeletedInfo(canRequestRestore: true, supportEmail: 'help@example.com');
  }
}

class _Bootstrap extends BootstrapController {
  _Bootstrap(super.ref, this.json);
  final Map<String, dynamic> json;
  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(BootstrapConfig.fromJson(json));
  }
}

Widget _routerApp(
  Widget home, {
  List<Override> overrides = const [],
  Locale locale = const Locale('en'),
  List<GoRoute> extra = const [],
}) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: '/login', builder: (_, _) => const Scaffold(body: Text('login page'))),
      ...extra,
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(
      routerConfig: router,
      theme: PrilaTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // In-app update is unavailable in tests (as on a sideloaded build): the store fallback runs.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('de.ffuf.in_app_update/methods'),
      (call) async => throw PlatformException(code: 'ERROR_API_NOT_AVAILABLE'),
    );
  });

  group('#19 Update now fallback', () {
    test('no store URL on Android → Play Store app, then Play Store web, for com.prila.customer', () {
      expect(updateLaunchCandidates(storeUrl: '', isAndroid: true), [
        Uri.parse('market://details?id=com.prila.customer'),
        Uri.parse('https://play.google.com/store/apps/details?id=com.prila.customer'),
      ]);
      expect(updateLaunchCandidates(storeUrl: null, isAndroid: true), hasLength(2));
    });

    test('a valid server URL is tried first; an unsafe one is ignored (fallback still offered)', () {
      final c = updateLaunchCandidates(storeUrl: 'https://play.google.com/store/apps/details?id=x', isAndroid: true);
      expect(c.first.toString(), 'https://play.google.com/store/apps/details?id=x');
      expect(c, hasLength(3));
      final bad = updateLaunchCandidates(storeUrl: 'https://evil.example.com/x', isAndroid: true);
      expect(bad.first.scheme, 'market');
      expect(bad.any((u) => u.host == 'evil.example.com'), isFalse);
    });

    test('iOS without a valid store URL has nothing to open (support is offered instead)', () {
      expect(updateLaunchCandidates(storeUrl: '', isAndroid: false), isEmpty);
      expect(updateLaunchCandidates(storeUrl: 'https://apps.apple.com/app/id1', isAndroid: false), hasLength(1));
    });

    List<Override> overrides(FakeLauncher launcher) => [
          bootstrapProvider.overrideWith((ref) => _Bootstrap(ref, const {})),
          externalLauncherProvider.overrideWithValue(launcher),
          supportConfigProvider.overrideWith(
            () => FixedSupportConfig(const SupportConfig(phone: '9876543210', whatsApp: '9876543210')),
          ),
        ];

    testWidgets('empty storeUrl opens the Play Store fallback', (tester) async {
      final launcher = FakeLauncher();
      await tester.pumpWidget(_routerApp(const UpdatePage(requiredUpdate: true), overrides: overrides(launcher)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('update_now')));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(launcher.opened, [Uri.parse('market://details?id=com.prila.customer')]);
      expect(find.byKey(const Key('update_call_support')), findsNothing);
    });

    testWidgets('when nothing opens: localized error + call / WhatsApp support (Telugu)', (tester) async {
      final launcher = FakeLauncher(canOpen: false);
      await tester.pumpWidget(_routerApp(
        const UpdatePage(requiredUpdate: true),
        overrides: overrides(launcher),
        locale: const Locale('te'),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('update_now')));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final te = lookupAppLocalizations(const Locale('te'));
      expect(find.text(te.updateStoreUnavailable), findsOneWidget);
      expect(find.text(te.updateContactSupport), findsOneWidget);
      expect(find.byKey(const Key('update_call_support')), findsOneWidget);
      expect(find.byKey(const Key('update_whatsapp_support')), findsOneWidget);
    });
  });

  group('#20 #26 tab deep links', () {
    test('push links: rides → Rides tab, wallet → Wallet tab, offers → Coupons or Wallet', () {
      expect(customerRouteFromData({'deepLink': 'prila://rides'}), '/home');
      expect(customerTabFromData({'deepLink': 'prila://rides'}), 1);
      expect(customerTabFromData({'deepLink': 'prila://wallet'}), 2);
      expect(customerRouteFromData({'deepLink': 'prila://offers'}, couponsEnabled: true), '/coupons');
      expect(customerTabFromData({'deepLink': 'prila://offers'}, couponsEnabled: true), isNull);
      expect(customerRouteFromData({'deepLink': 'prila://offers'}), '/home');
      expect(customerTabFromData({'deepLink': 'prila://offers'}), 2);
      expect(customerTabFromData({'deepLink': 'prila://home'}), isNull);
    });

    test('openCustomerPushTarget: /home always via go, then the tab; other screens are pushed', () {
      final log = <String>[];
      void run(Map<String, dynamic> d, {bool coupons = false, String? fallback}) => openCustomerPushTarget(
            d,
            couponsEnabled: coupons,
            go: (p) => log.add('go $p'),
            push: (p) => log.add('push $p'),
            selectTab: (i) => log.add('tab $i'),
            fallback: fallback,
          );
      run({'deepLink': 'prila://wallet'});
      run({'deepLink': 'prila://rides'});
      run({'deepLink': 'prila://offers'}, coupons: true);
      run({'deepLink': 'prila://home'});
      run({'deepLink': 'prila://ride/r1'});
      run({}, fallback: '/notifications');
      expect(log, [
        'go /home', 'tab 2',
        'go /home', 'tab 1',
        'push /coupons',
        'go /home',
        'push /ride/r1',
        'push /notifications',
      ]);
    });

    test('promo banner links: rides / wallet are tabs, offers opens Coupons', () {
      expect(AccountAction.fromLink('prila://rides')?.type, AccountActionType.tab);
      expect(AccountAction.fromLink('prila://wallet')?.value, 'wallet');
      final offers = AccountAction.fromLink('prila://offers');
      expect(offers?.type, AccountActionType.route);
      expect(offers?.value, '/coupons');
    });

    testWidgets('promo banner tab action reaches the tab callback (was a no-op)', (tester) async {
      final tabs = <int>[];
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => runAccountAction(context, AccountAction.fromLink('prila://rides')!, onSelectTab: tabs.add),
            child: const Text('cta'),
          ),
        ),
      ));
      await tester.tap(find.text('cta'));
      await tester.pump();
      expect(tabs, [1]);
    });
  });

  group('#21 Add coupon code', () {
    List<Override> base() => [
          walletSummaryProvider.overrideWith((ref) async => WalletSummary.empty),
          couponsEnabledProvider.overrideWithValue(true),
          availableCouponsProvider.overrideWith((ref) async => const <CouponOffer>[]),
        ];

    testWidgets('opens Coupons with the code field focused; plain Coupons does not', (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_routerApp(
        const Scaffold(body: WalletTab()),
        overrides: base(),
        extra: [GoRoute(path: '/coupons', builder: (_, _) => const CouponsPage())],
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('wallet-add-coupon-code')));
      await tester.pumpAndSettle();
      EditableText field() => tester.widget<EditableText>(
            find.descendant(of: find.byKey(const ValueKey('coupon-code-input')), matching: find.byType(EditableText)),
          );
      expect(field().focusNode.hasFocus, isTrue);

      // Back, then the browse row: no focus this time (the request was one-shot).
      await tester.tap(find.byKey(const ValueKey('coupons-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coupons').first);
      await tester.pumpAndSettle();
      expect(field().focusNode.hasFocus, isFalse);
    });
  });

  group('#22 Settings double-tap guard', () {
    Future<void> pumpSettings(WidgetTester tester, List<Override> o) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_routerApp(const SettingsPage(), overrides: [
        riderPhoneProvider.overrideWith((ref) async => null),
        ...o,
      ]));
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('Logout: double tap opens one dialog and calls the API once', (tester) async {
      final auth = _FakeAuth();
      await pumpSettings(tester, [authRepositoryProvider.overrideWithValue(auth)]);
      final row = find.byKey(const ValueKey('settings-logout'));
      await tester.tap(row);
      await tester.tap(row, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Logout')));
      await tester.pump(const Duration(milliseconds: 300));
      // In flight: rows are disabled, re-taps do nothing.
      await tester.tap(row, warnIfMissed: false);
      await tester.tap(find.byKey(const ValueKey('settings-delete-account')), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsNothing);
      expect(auth.logouts, 1);
      auth.gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('login page'), findsOneWidget);
    });

    testWidgets('Delete confirm warns that a restore needs email support and works only once', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpSettings(tester, [accountProfileProvider.overrideWith((ref) async => const AccountProfile())]);
      await tester.tap(find.byKey(const ValueKey('settings-delete-account')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(l10n.settingsDeleteAccountBody), findsOneWidget);
      expect(l10n.settingsDeleteAccountBody, contains('only once'));
    });

    testWidgets('Delete confirm says permanent once the one-time restore was used', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpSettings(tester, [
        accountProfileProvider.overrideWith((ref) async => const AccountProfile(accountRestoreUsed: true)),
      ]);
      await tester.tap(find.byKey(const ValueKey('settings-delete-account')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(l10n.settingsDeleteAccountBodyPermanent), findsOneWidget);
    });

    testWidgets('Delete account: double tap → one dialog, one API call', (tester) async {
      final support = _FakeSupport();
      final auth = _FakeAuth()..gate.complete();
      await pumpSettings(tester, [
        supportRepositoryProvider.overrideWithValue(support),
        authRepositoryProvider.overrideWithValue(auth),
        accountProfileProvider.overrideWith((ref) async => const AccountProfile()),
      ]);
      final row = find.byKey(const ValueKey('settings-delete-account'));
      await tester.tap(row);
      await tester.tap(row, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsOneWidget);
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.tap(find.text(l10n.settingsDeleteAccountAction));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(row, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsNothing);
      expect(support.deletes, 1);
      support.gate.complete();
      // The row's spinner keeps animating while the popup is open: pump fixed frames, not settle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // Deleted: the non-dismissible restore popup comes first; sign-out waits for Done.
      expect(find.byKey(const ValueKey('account-deleted-restorable')), findsOneWidget);
      expect(auth.logouts, 0);
      await tester.tap(find.byKey(const ValueKey('account-deleted-done')));
      await tester.pumpAndSettle();
      expect(auth.logouts, 1);
    });
  });

  group('#23 placeholders hidden', () {
    testWidgets('Account tab has no "Earn by driving" entry', (tester) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          theme: PrilaTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: AccountTab(onSelectTab: (_) {})),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Earn by driving'), findsNothing);
      expect(find.text('Join as a Prila Pilot'), findsNothing);
      expect(find.text('Dark Mode'), findsOneWidget); // the rest of App & More is intact
    });

    test('placeholder sources are gone (Add stop pill, Invoice, Add tip)', () {
      final confirm = File('lib/features/booking/presentation/confirm_ride_page.dart').readAsStringSync();
      final trip = File('lib/features/rides/presentation/trip_details_page.dart').readAsStringSync();
      expect(confirm.contains('_AddStopPill'), isFalse);
      expect(confirm.contains('l10n.addStop'), isFalse);
      expect(trip.contains('l10n.invoice'), isFalse);
      expect(trip.contains('l10n.addTip'), isFalse);
    });
  });

  group('#24 #25 localization and errors', () {
    testWidgets('ErrorState Retry button is Telugu in Telugu', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: PrilaTheme.light(),
        locale: const Locale('te'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: ErrorState(message: 'x', onRetry: () {})),
      ));
      expect(find.text('మళ్లీ ప్రయత్నించండి'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    test('errorText maps failures to localized lines, never raw text', () {
      for (final locale in const [Locale('en'), Locale('te')]) {
        final l10n = lookupAppLocalizations(locale);
        expect(errorText(l10n, const NetworkFailure()), l10n.noInternet);
        expect(errorText(l10n, const SocketException('x')), l10n.noInternet);
        expect(
          errorText(l10n, DioException(requestOptions: RequestOptions(), type: DioExceptionType.connectionError)),
          l10n.noInternet,
        );
        expect(errorText(l10n, const UnauthorizedFailure()), l10n.errorSignInAgain);
        expect(errorText(l10n, const RateLimitFailure('slow down')), l10n.errorTooManyRequests);
        expect(errorText(l10n, const ServerFailure('Internal: stack trace')), l10n.errorGeneric);
        expect(errorText(l10n, StateError('boom')), l10n.errorGeneric);
      }
    });

    test('saved places and notifications no longer render e.toString()', () {
      for (final p in [
        'lib/features/account/presentation/saved_places_page.dart',
        'lib/features/notifications/presentation/notifications_page.dart',
      ]) {
        final src = File(p).readAsStringSync();
        expect(src.contains('ErrorState(message: e.toString()'), isFalse, reason: p);
        expect(src.contains('ErrorState(message: errorText(l10n, e)'), isTrue, reason: p);
      }
    });
  });

  group('student ID temp photos', () {
    test('release removes the cached file and never throws', () async {
      final dir = await Directory.systemTemp.createTemp('prila_student');
      addTearDown(() => dir.delete(recursive: true));
      final f = File('${dir.path}/front.jpg')..writeAsBytesSync([1, 2, 3]);
      final photos = PickerCache(directory: () async => dir);
      await photos.release([f]);
      expect(f.existsSync(), isFalse);
      await photos.release([f]); // already gone
      await photos.release([null]);
    });

    test('presigned upload URL must be https (dev http only to a local emulator in debug)', () {
      expect(StudentRepository.isSafeUploadUrl('https://bucket.r2.example.com/k?sig=1'), isTrue);
      expect(StudentRepository.isSafeUploadUrl('http://bucket.example.com/k', release: true), isFalse);
      expect(StudentRepository.isSafeUploadUrl('http://bucket.example.com/k', release: false), isFalse);
      expect(StudentRepository.isSafeUploadUrl('http://10.0.2.2:9000/k', release: false), isTrue);
      expect(StudentRepository.isSafeUploadUrl('http://10.0.2.2:9000/k', release: true), isFalse);
      expect(StudentRepository.isSafeUploadUrl('https://u:p@evil.com/k'), isFalse);
      expect(StudentRepository.isSafeUploadUrl('file:///etc/passwd'), isFalse);
      expect(StudentRepository.isSafeUploadUrl(null), isFalse);
    });
  });

  group('DEMO_OTP release guard', () {
    const https = ['https://api.prila.in/api/v1', 'https://api.prila.in'];
    test('release + DEMO_OTP=true fails start-up', () {
      expect(
        () => AppEnv.assertSecureForRelease(release: true, demo: true, urls: https),
        throwsA(isA<StateError>().having((e) => e.message, 'message', contains('DEMO_OTP'))),
      );
    });

    test('release without demo passes; debug with demo is allowed', () {
      AppEnv.assertSecureForRelease(release: true, demo: false, urls: https);
      AppEnv.assertSecureForRelease(release: false, demo: true, urls: const ['http://10.0.2.2:4000']);
    });

    test('release still rejects plain http', () {
      expect(
        () => AppEnv.assertSecureForRelease(release: true, demo: false, urls: const ['http://x']),
        throwsStateError,
      );
    });
  });
}
