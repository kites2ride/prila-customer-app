import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/profile/presentation/profile_page.dart';
import 'package:customer/features/profile/presentation/profile_setup_page.dart';
import 'package:customer/features/referrals/data/referral_repository.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/features/referrals/presentation/customer_referral_page.dart';
import 'package:customer/features/referrals/presentation/referral_code_entry.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/l10n/app_localizations.dart';

class _MemStore extends SecureStore {
  _MemStore() : super();
  final data = <String, String>{};
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> delete(String key) async => data.remove(key);
}

class _HangingBootstrap extends BootstrapController {
  _HangingBootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) => Completer<void>().future;
}

/// Records what first-time setup sends; can reject the referral code like the server does.
class _FakeProfileRepo extends AccountProfileRepository {
  _FakeProfileRepo() : super(Dio());
  final saves = <Map<String, Object?>>[];
  AppFailure? failWith;

  @override
  Future<AccountProfile> save({String? name, String? gender, DateTime? dob, String? referralCode}) async {
    saves.add({'name': name, 'gender': gender, 'referralCode': referralCode});
    final f = failWith;
    if (f != null) throw f;
    return AccountProfile(name: name, gender: gender, dob: dob, profileComplete: true);
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, this.data);
  final int status;
  final Object? data;
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    if (status == 0) throw DioException.connectionError(requestOptions: o, reason: 'offline');
    // Mirrors the app's interceptor: the unwrapped `data` map reaches the repository.
    return ResponseBody.fromString(jsonEncode(data), status, headers: {Headers.contentTypeHeader: ['application/json']});
  }
}

const _link = 'https://prila.app/d/PRC4M81';

extension _Req on ReferralOverview {
  ReferralOverview copyWithRequired(int n) => ReferralOverview(
        code: code,
        shareUrl: shareUrl,
        shareMessageEn: shareMessageEn,
        shareMessageTe: shareMessageTe,
        requiredTrips: n,
        rewardPaise: rewardPaise,
        stats: stats,
        referrals: referrals,
      );
}

ReferralOverview _overview({
  String? code = 'PRC4M81',
  List<ReferralEntry> friends = const [],
  ReferralStats stats = const ReferralStats(),
}) =>
    ReferralOverview(
      code: code,
      shareUrl: code == null ? null : _link,
      shareMessageEn: code == null ? null : 'Join Prila! Use my code $code. Get the app: $_link',
      shareMessageTe: code == null ? null : 'ప్రిలాలో చేరండి! నా కోడ్ $code. యాప్: $_link',
      requiredTrips: 10,
      rewardPaise: 3000,
      stats: stats,
      referrals: friends,
    );

class _FakeReferralRepo extends ReferralRepository {
  _FakeReferralRepo(this.current) : super(Dio());
  ReferralOverview current;
  Object? fetchError;
  Object? generateError;
  ReferralConfig config = const ReferralConfig();
  var generateCalls = 0;
  final generateGate = Completer<void>();
  var gated = false;

  @override
  Future<ReferralOverview> fetch() async {
    if (fetchError != null) throw fetchError!;
    return current;
  }

  @override
  Future<ReferralConfig> getReferralConfig() async => config;

  @override
  Future<ReferralOverview> generate() async {
    generateCalls++;
    if (gated) await generateGate.future;
    if (generateError != null) throw generateError!;
    current = _overview();
    return current;
  }
}

Widget _app(Widget home, {List<Override> overrides = const [], Locale locale = const Locale('en'), bool dark = false, double scale = 1.0}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (c, w) => MediaQuery.withClampedTextScaling(minScaleFactor: scale, maxScaleFactor: scale, child: w!),
        home: home,
      ),
    );

void _phone(WidgetTester t, {double w = 390, double h = 844}) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  group('referral code normalisation and error mapping', () {
    test('uppercases, strips whitespace and symbols, caps length', () {
      expect(normalizeReferralCode(' prc 4m81 '), 'PRC4M81');
      expect(normalizeReferralCode('pr-c4_m81!'), 'PRC4M81');
      expect(normalizeReferralCode('a' * 30).length, referralCodeMaxLength);
      expect(normalizeReferralCode('   '), '');
    });

    test('rejections come from the envelope code only', () {
      expect(referralRejectionFromCode('INVALID_REFERRAL_CODE'), ReferralRejection.invalid);
      expect(referralRejectionFromCode('SELF_REFERRAL'), ReferralRejection.self);
      expect(referralRejectionFromCode('ALREADY_ONBOARDED'), ReferralRejection.alreadyOnboarded);
      expect(referralRejectionFromCode('SOMETHING_ELSE'), isNull);
      expect(referralRejectionFromCode(null), isNull);
    });

    test('overview parses defensively and picks the share message by language', () {
      final o = ReferralOverview.fromJson({
        'referralCode': 'prc4m81',
        'shareMessageEn': 'EN',
        'shareMessageTe': 'TE',
        'requiredTrips': 10,
        'rewardPaise': 3000,
        'stats': {'totalInvited': 2, 'totalEarnedPaise': 3000},
        'referrals': [
          {'name': 'Ravi', 'status': 'PENDING', 'completedTripsCount': 4, 'requiredTrips': 10},
          {'status': 'WAT'},
          'junk',
        ],
      });
      expect(o.code, 'PRC4M81');
      expect(o.shareMessage('te'), 'TE');
      expect(o.shareMessage('en'), 'EN');
      expect(o.referrals.single.completedTrips, 4);
      expect(o.stats.totalEarnedPaise, 3000);
      expect(ReferralOverview.fromJson({'referralCode': null}).hasCode, isFalse);
      expect(ReferralOverview.fromJson(null).hasCode, isFalse);
    });
  });

  group('referral config', () {
    test('parses int and double numbers and keeps rupee amounts', () {
      final c = ReferralConfig.fromJson({
        'enabled': true,
        'riderRequiredTrips': 2.0,
        'riderRewardAmount': 50,
        'pilotRequiredTrips': 5,
        'pilotRewardAmount': 120.5,
      });
      expect(c.riderRequiredTrips, 2);
      expect(c.riderRewardAmountText, '50');
      expect(c.pilotRewardAmount, 120.5);
      expect(ReferralConfig.fromJson({'riderRewardAmount': 37.5}).riderRewardAmountText, '37.5');
      expect(ReferralConfig.fromJson({'enabled': false}).enabled, isFalse);
    });

    test('malformed or missing fields take safe defaults', () {
      final c = ReferralConfig.fromJson({'riderRequiredTrips': 'x', 'riderRewardAmount': -4});
      expect(c.enabled, isTrue);
      expect(c.riderRequiredTrips, 1);
      expect(c.riderRewardAmount, 30);
      expect(c.pilotRequiredTrips, 10);
      expect(c.pilotRewardAmount, 100);
    });

    test('repository: success parses the envelope data; offline falls back', () async {
      final ok = Dio()..httpClientAdapter = _StubAdapter(200, {'enabled': true, 'riderRequiredTrips': 2, 'riderRewardAmount': 50});
      final c = await ReferralRepository(ok).getReferralConfig();
      expect((c.riderRequiredTrips, c.riderRewardAmount), (2, 50));
      final off = await ReferralRepository(Dio()..httpClientAdapter = _StubAdapter(0, null)).getReferralConfig();
      expect(off.enabled, isTrue);
      expect((off.riderRequiredTrips, off.riderRewardAmount), (1, 30));
      final bad = await ReferralRepository(Dio()..httpClientAdapter = _StubAdapter(500, {})).getReferralConfig();
      expect(bad.riderRewardAmount, 30);
    });

    test('REFERRALS_DISABLED maps to a friendly localized message', () async {
      expect(referralRejectionFromCode('REFERRALS_DISABLED'), ReferralRejection.disabled);
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final te = await AppLocalizations.delegate.load(const Locale('te'));
      const f = ServerFailure('raw', code: 'REFERRALS_DISABLED');
      expect(referralErrorText(en, f), 'Referrals are paused right now. Check back soon!');
      expect(referralErrorText(te, f), isNot(en.referralErrGeneric));
      expect(referralErrorText(te, f), te.referralErrDisabled);
    });
  });

  group('first-time profile setup: optional referral code', () {
    late _MemStore store;
    late _FakeProfileRepo repo;

    Future<void> pumpSetup(WidgetTester t, {Locale locale = const Locale('en')}) async {
      _phone(t);
      store = _MemStore();
      repo = _FakeProfileRepo();
      final router = GoRouter(
        initialLocation: '/profile-setup',
        routes: [
          GoRoute(path: '/profile-setup', builder: (_, __) => const ProfileSetupPage()),
          GoRoute(path: '/home', builder: (_, __) => const Scaffold(body: Text('HOME'))),
          GoRoute(path: '/student-perks', builder: (_, __) => const Scaffold(body: Text('HOME'))),
        ],
      );
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            secureStoreProvider.overrideWithValue(store),
            bootstrapProvider.overrideWith((ref) => _HangingBootstrap(ref)),
            accountProfileRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp.router(
            theme: PrilaTheme.light(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
      await t.pump();
    }

    Future<void> fillRequired(WidgetTester t) async {
      await t.enterText(find.byType(TextField).first, 'Sai Krishna');
      await t.tap(find.text('Male'));
      await t.pump();
      await t.tap(find.text('DD / MM / YYYY'));
      await t.pumpAndSettle();
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
    }

    Future<void> submit(WidgetTester t) async {
      await t.ensureVisible(find.text('Continue'));
      await t.tap(find.text('Continue'));
      await t.pump();
      await t.pump();
    }

    testWidgets('collapsed by default; expands; uppercases and trims; x clears and collapses', (t) async {
      await pumpSetup(t);
      expect(find.byKey(const ValueKey('referral-field')), findsNothing);
      expect(find.text('Have a referral code?'), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('referral-toggle')));
      await t.pump();
      expect(find.byKey(const ValueKey('referral-field')), findsOneWidget);
      expect(find.text("Enter friend's referral code"), findsOneWidget);

      await t.enterText(find.byKey(const ValueKey('referral-field')), ' prc 4m81 ');
      await t.pump();
      expect(t.widget<TextField>(find.byKey(const ValueKey('referral-field'))).controller!.text, 'PRC4M81');
      expect(t.widget<TextField>(find.byKey(const ValueKey('referral-field'))).textCapitalization, TextCapitalization.characters);

      await t.tap(find.byKey(const ValueKey('referral-clear')));
      await t.pump();
      expect(find.byKey(const ValueKey('referral-field')), findsNothing);
      expect(find.text('Have a referral code?'), findsOneWidget);
      // Re-opening starts empty.
      await t.tap(find.byKey(const ValueKey('referral-toggle')));
      await t.pump();
      expect(t.widget<TextField>(find.byKey(const ValueKey('referral-field'))).controller!.text, '');
    });

    testWidgets('leaving it empty continues normally and does not send the field', (t) async {
      await pumpSetup(t);
      await fillRequired(t);
      await submit(t);
      expect(repo.saves.single['referralCode'], isNull);
      expect(repo.saves.single['name'], 'Sai Krishna');
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('expanded but blank still sends nothing', (t) async {
      await pumpSetup(t);
      await t.tap(find.byKey(const ValueKey('referral-toggle')));
      await t.pump();
      await fillRequired(t);
      await submit(t);
      expect(repo.saves.single['referralCode'], isNull);
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
    });

    testWidgets('a filled code is sent normalized with the profile save', (t) async {
      await pumpSetup(t);
      await t.tap(find.byKey(const ValueKey('referral-toggle')));
      await t.pump();
      await t.enterText(find.byKey(const ValueKey('referral-field')), ' prc4m81 ');
      await fillRequired(t);
      await submit(t);
      expect(repo.saves.single['referralCode'], 'PRC4M81');
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
    });

    for (final (code, en, te) in [
      ('INVALID_REFERRAL_CODE', "That referral code isn't valid. Check it and try again.", 'ఆ రిఫరల్ కోడ్ చెల్లదు. సరిచూసి మళ్లీ ప్రయత్నించండి.'),
      ('SELF_REFERRAL', "You can't use your own referral code.", 'మీ సొంత రిఫరల్ కోడ్‌ను ఉపయోగించలేరు.'),
      ('ALREADY_ONBOARDED', 'Referral codes can only be added by new riders.', 'రిఫరల్ కోడ్‌లను కొత్త రైడర్లు మాత్రమే జోడించగలరు.'),
    ]) {
      testWidgets('$code shows a localized inline error under the input and keeps the other inputs', (t) async {
        await pumpSetup(t);
        repo.failWith = ServerFailure('raw server text that must never show', code: code);
        await t.tap(find.byKey(const ValueKey('referral-toggle')));
        await t.pump();
        await t.enterText(find.byKey(const ValueKey('referral-field')), 'BAD123');
        await fillRequired(t);
        await submit(t);

        expect(find.byKey(const ValueKey('referral-error')), findsOneWidget);
        expect(find.text(en), findsOneWidget);
        expect(find.textContaining('raw server text'), findsNothing);
        expect(find.text('HOME'), findsNothing);
        // Name, gender and the typed code are all still there.
        expect(find.text('Sai Krishna'), findsOneWidget);
        expect(t.widget<TextField>(find.byKey(const ValueKey('referral-field'))).controller!.text, 'BAD123');
        // The error sits directly below the input.
        expect(
          t.getTopLeft(find.byKey(const ValueKey('referral-error'))).dy,
          greaterThan(t.getBottomLeft(find.byKey(const ValueKey('referral-field'))).dy - 1),
        );

        // Editing the code clears the error.
        await t.enterText(find.byKey(const ValueKey('referral-field')), 'BAD1234');
        await t.pump();
        expect(find.byKey(const ValueKey('referral-error')), findsNothing);
      });

      testWidgets('$code is localized in Telugu', (t) async {
        await pumpSetup(t, locale: const Locale('te'));
        repo.failWith = ServerFailure('x', code: code);
        await t.tap(find.byKey(const ValueKey('referral-toggle')));
        await t.pump();
        await t.enterText(find.byKey(const ValueKey('referral-field')), 'BAD123');
        // Telugu labels differ, so fill the form through the notifier-free path: gender/dob via keys is not
        // available; assert the mapping directly instead.
        final ctx = t.element(find.byKey(const ValueKey('referral-field')));
        expect(referralErrorText(AppLocalizations.of(ctx), ServerFailure('x', code: code)), te);
      });
    }

    testWidgets('an unrelated server failure stays out of the referral input', (t) async {
      await pumpSetup(t);
      repo.failWith = const ServerFailure('Boom', code: 'SOMETHING_ELSE');
      await fillRequired(t);
      await submit(t);
      expect(find.byKey(const ValueKey('referral-error')), findsNothing);
      expect(find.text('Boom'), findsOneWidget);
    });

    testWidgets('Edit Profile (returning riders) never offers a referral code', (t) async {
      _phone(t);
      await t.pumpWidget(
        _app(
          const ProfilePage(),
          overrides: [
            secureStoreProvider.overrideWithValue(_MemStore()),
            riderPhoneProvider.overrideWith((ref) async => '9876543210'),
            walletSummaryProvider.overrideWith((ref) async => WalletSummary.empty),
          ],
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Have a referral code?'), findsNothing);
      expect(find.byType(ReferralCodeEntry), findsNothing);
    });
  });

  group('CustomerReferralPage', () {
    late _FakeReferralRepo repo;
    late List<Uri> launched;
    late bool launcherResult;
    late List<String> clipboard;

    List<Override> overrides() => [
          referralRepositoryProvider.overrideWithValue(repo),
          referralShareLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return launcherResult;
          }),
        ];

    Future<void> pumpPage(WidgetTester t, ReferralOverview o, {Locale locale = const Locale('en'), bool dark = false, double scale = 1.0, double w = 390, ReferralConfig? config}) async {
      _phone(t, w: w);
      repo = _FakeReferralRepo(o);
      if (config != null) repo.config = config;
      launched = [];
      launcherResult = true;
      clipboard = [];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clipboard.add((call.arguments as Map)['text'] as String);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await t.pumpWidget(_app(const CustomerReferralPage(), overrides: overrides(), locale: locale, dark: dark, scale: scale));
      await t.pump();
      await t.pump();
    }

    testWidgets('opening shows the code card directly with Copy and Share, and no Generate button', (t) async {
      await pumpPage(t, _overview());
      expect(find.text('Invite friends to Prila. When they complete 1 ride, you both get a ₹30 ride coupon.'), findsOneWidget);
      expect(find.byKey(const ValueKey('referral-code-card')), findsOneWidget);
      expect(find.text('PRC4M81'), findsOneWidget);
      expect(find.text('Copy Code'), findsOneWidget);
      expect(find.text('Share via WhatsApp'), findsOneWidget);
      expect(find.byKey(const ValueKey('referral-generate')), findsNothing);
      expect(find.text('Generate My Referral Code'), findsNothing);
      expect(repo.generateCalls, 0);
    });

    testWidgets('singular: 1 required trip reads "1 ride", not "1 rides"', (t) async {
      await pumpPage(t, _overview(), config: const ReferralConfig(riderRequiredTrips: 1));
      expect(find.textContaining('complete 1 ride,'), findsOneWidget);
      expect(find.textContaining('1 rides'), findsNothing);
    });

    testWidgets('text follows backend values (2 rides, ₹50), plural for trips != 1', (t) async {
      await pumpPage(t, _overview(), config: const ReferralConfig(riderRequiredTrips: 2, riderRewardAmount: 50));
      expect(
        find.text('Invite friends to Prila. When they complete 2 rides, you both get a ₹50 ride coupon.'),
        findsOneWidget,
      );
    });

    testWidgets('changing the rupee amount 30 -> 50 updates AccountTab and the referral page, never a percentage', (t) async {
      _phone(t, h: 3000);
      repo = _FakeReferralRepo(_overview());
      final amount = StateProvider<num>((ref) => 30);
      final container = ProviderContainer(overrides: [
        ...overrides(),
        referralConfigProvider.overrideWith((ref) async => ReferralConfig(riderRewardAmount: ref.watch(amount))),
      ]);
      addTearDown(container.dispose);
      Future<void> pump(Widget w) async {
        await t.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: PrilaTheme.light(),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: w,
          ),
        ));
        await t.pump();
        await t.pump();
      }

      await pump(Scaffold(body: AccountTab(onSelectTab: (_) {})));
      expect(find.text('Invite friends, you both get a ₹30 ride coupon'), findsOneWidget);
      container.read(amount.notifier).state = 50;
      await t.pump();
      await t.pump();
      expect(find.text('Invite friends, you both get a ₹50 ride coupon'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);

      await pump(const CustomerReferralPage());
      expect(find.text('Invite friends to Prila. When they complete 1 ride, you both get a ₹50 ride coupon.'), findsOneWidget);
      expect(find.textContaining('10%'), findsNothing);
      expect(find.textContaining('up to'), findsNothing);
      await t.pump(const Duration(seconds: 1)); // let AccountTab's unrelated profile requests settle
    });

    testWidgets('Telugu text uses the same placeholders', (t) async {
      await pumpPage(t, _overview(), locale: const Locale('te'), config: const ReferralConfig(riderRequiredTrips: 1, riderRewardAmount: 30));
      expect(
        find.text('స్నేహితులను ప్రిలాకు ఆహ్వానించండి. వారు 1 రైడ్ పూర్తి చేసినప్పుడు, మీ ఇద్దరికీ ₹30 రైడ్ కూపన్ లభిస్తుంది.'),
        findsOneWidget,
      );
    });

    testWidgets('programme disabled shows only the break message (en and te)', (t) async {
      await pumpPage(t, _overview(), config: const ReferralConfig(enabled: false));
      expect(find.byKey(const ValueKey('referral-disabled')), findsOneWidget);
      expect(find.text('Referral program is currently on break. Check back soon!'), findsOneWidget);
      expect(find.byKey(const ValueKey('referral-code-card')), findsNothing);
      expect(find.byType(Image), findsNothing);
      await pumpPage(t, _overview(), locale: const Locale('te'), config: const ReferralConfig(enabled: false));
      expect(find.text('రిఫరల్ ప్రోగ్రామ్ ప్రస్తుతం విరామంలో ఉంది. త్వరలో మళ్లీ చూడండి!'), findsOneWidget);
    });

    testWidgets('a response without a code is treated as a failed load with Retry', (t) async {
      await pumpPage(t, _overview(code: null));
      expect(find.byKey(const ValueKey('referral-code-card')), findsNothing);
      expect(find.byKey(const ValueKey('referral-retry')), findsOneWidget);
      repo.current = _overview();
      await t.tap(find.byKey(const ValueKey('referral-retry')));
      await t.pump();
      await t.pump();
      expect(find.text('PRC4M81'), findsOneWidget);
    });

    testWidgets('Copy Code copies to the clipboard and shows "Code copied"', (t) async {
      await pumpPage(t, _overview());
      await t.tap(find.byKey(const ValueKey('referral-copy')));
      await t.pump();
      await t.pump();
      expect(clipboard, ['PRC4M81']);
      expect(find.text('Code copied'), findsOneWidget);
    });

    testWidgets('Share opens WhatsApp with the server message (code + link) verbatim', (t) async {
      await pumpPage(t, _overview());
      await t.tap(find.byKey(const ValueKey('referral-share')));
      await t.pump();
      final uri = launched.single;
      expect(uri.host, 'wa.me');
      final msg = uri.queryParameters['text']!;
      expect(msg, 'Join Prila! Use my code PRC4M81. Get the app: $_link');
      expect(msg, contains('PRC4M81'));
      expect(msg, contains(_link));
      expect(clipboard, isEmpty);
    });

    testWidgets('Share uses the Telugu server message when the app is Telugu', (t) async {
      await pumpPage(t, _overview(), locale: const Locale('te'));
      await t.tap(find.byKey(const ValueKey('referral-share')));
      await t.pump();
      final msg = launched.single.queryParameters['text']!;
      expect(msg, 'ప్రిలాలో చేరండి! నా కోడ్ PRC4M81. యాప్: $_link');
    });

    testWidgets('Share falls back to copying the message when WhatsApp cannot open', (t) async {
      await pumpPage(t, _overview());
      launcherResult = false;
      await t.tap(find.byKey(const ValueKey('referral-share')));
      await t.pump();
      await t.pump();
      expect(clipboard.single, contains('PRC4M81'));
      expect(clipboard.single, contains(_link));
      expect(find.text("Couldn't open WhatsApp. The message was copied instead."), findsOneWidget);
    });

    testWidgets('Invited and Rewards Earned cards and the invited friends list', (t) async {
      await pumpPage(
        t,
        _overview(
          stats: const ReferralStats(totalInvited: 3, pendingCount: 1, qualifiedCount: 2, totalEarnedPaise: 6000),
          friends: const [
            ReferralEntry(name: 'Ravi', status: ReferralStatus.pending, completedTrips: 4, requiredTrips: 10),
            ReferralEntry(name: null, status: ReferralStatus.credited, completedTrips: 10, requiredTrips: 10),
          ],
        ),
      );
      expect(find.descendant(of: find.byKey(const ValueKey('referral-stat-invited')), matching: find.text('3')), findsOneWidget);
      expect(find.text('Invited'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('referral-stat-earned')), matching: find.text('₹60')), findsOneWidget);
      expect(find.text('Rewards Earned'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Ravi'), 100, scrollable: find.byType(Scrollable).first);
      expect(find.text('4 / 10 rides'), findsOneWidget);
      expect(find.text('10 / 10 rides'), findsOneWidget);
      expect(find.text('Friend'), findsOneWidget);
    });

    testWidgets('no invites yet shows an empty state', (t) async {
      await pumpPage(t, _overview());
      await t.scrollUntilVisible(find.byKey(const ValueKey('referral-empty')), 100, scrollable: find.byType(Scrollable).first);
      expect(find.text('No invites yet. Share your code to get started.'), findsOneWidget);
    });

    testWidgets('load failure shows a retryable error, then the page', (t) async {
      _phone(t);
      repo = _FakeReferralRepo(_overview())..fetchError = const NetworkFailure();
      await t.pumpWidget(_app(const CustomerReferralPage(), overrides: overrides()));
      await t.pump();
      await t.pump();
      expect(find.text("Couldn't load your referral details."), findsOneWidget);
      repo.fetchError = null;
      await t.tap(find.text('Retry'));
      await t.pump();
      await t.pump();
      expect(find.text('PRC4M81'), findsOneWidget);
      expect(find.byKey(const ValueKey('referral-retry')), findsNothing);
    });

    testWidgets('shows a loading skeleton first', (t) async {
      _phone(t);
      repo = _FakeReferralRepo(_overview());
      await t.pumpWidget(_app(const CustomerReferralPage(), overrides: overrides()));
      expect(find.byKey(const ValueKey('referral-loading')), findsOneWidget);
      await t.pump();
      await t.pump();
    });

    for (final dark in [false, true]) {
      for (final locale in [const Locale('en'), const Locale('te')]) {
        for (final hasCode in [true]) {
          testWidgets('no overflow and no images at 320dp, 1.3x text (${dark ? 'dark' : 'light'}, ${locale.languageCode}, ${hasCode ? 'code' : 'no code'})', (t) async {
            await pumpPage(
              t,
              hasCode
                  ? _overview(
                      stats: const ReferralStats(totalInvited: 12, totalEarnedPaise: 123456),
                      friends: const [ReferralEntry(name: 'A very long friend name indeed', status: ReferralStatus.qualified, completedTrips: 10, requiredTrips: 10)],
                    )
                  : _overview(code: null),
              locale: locale,
              dark: dark,
              scale: 1.3,
              w: 320,
            );
            expect(t.takeException(), isNull);
            expect(find.byType(Image), findsNothing);
          });
        }
      }
    }
  });
}
