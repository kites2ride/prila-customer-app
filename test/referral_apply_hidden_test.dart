import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/profile/presentation/profile_setup_page.dart';
import 'package:customer/features/referrals/data/referral_repository.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/features/referrals/presentation/customer_referral_page.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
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

class _FlagsBootstrap extends BootstrapController {
  _FlagsBootstrap(super.ref);
  @override
  Future<void> refresh({double? lat, double? lng}) async {
    state = AsyncValue.data(BootstrapConfig.fromJson({'flags': {'referrals': true}}));
  }
}

class _FakeReferralRepo extends ReferralRepository {
  _FakeReferralRepo(this.overview) : super(Dio());
  ReferralOverview overview;
  final applied = <String>[];
  @override
  Future<ReferralOverview> fetch() async => overview;
  @override
  Future<ReferralConfig> getReferralConfig() async => ReferralConfig.fallback;
  @override
  Future<void> apply(String referralCode) async => applied.add(referralCode);
}

class _FakeProfileRepo extends AccountProfileRepository {
  _FakeProfileRepo(this.fetched) : super(Dio());
  AccountProfile fetched;
  @override
  Future<AccountProfile> fetch() async => fetched;
  @override
  Future<AccountProfile> save({String? name, String? gender, DateTime? dob, String? referralCode}) async =>
      AccountProfile(name: name, gender: gender, dob: dob, profileComplete: true);
}

Widget _host(Widget home, List<Override> overrides) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: PrilaTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      ),
    );

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(390, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

const _referred = ReferralApplyState(referredByCode: 'PRC4M81', canApply: false);

final _add = find.text('Add referral code');
final _have = find.text('Have a referral code?');

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('ReferralApplyState parses defensively', () {
    expect(ReferralApplyState.fromJson(null).canApply, isTrue);
    expect(ReferralApplyState.fromJson({}).canApply, isTrue);
    expect(ReferralApplyState.fromJson({'canApplyReferral': false}).canApply, isFalse);
    final s = ReferralApplyState.fromJson({'referredByCode': 'prc4m81'});
    expect(s.referredByCode, 'PRC4M81');
    expect(s.canApply, isFalse); // a code on file wins over a missing/true flag
    expect(ReferralApplyState.fromJson({'referredByCode': 'X1', 'canApplyReferral': true}).canApply, isFalse);
    expect(ReferralApplyState.fromJson({'referral': {'referredByCode': 'AB12'}}).canApply, isFalse);
    expect(referralRejectionFromCode('ALREADY_REFERRED'), ReferralRejection.alreadyReferred);
  });

  group('Wallet', () {
    testWidgets('canApplyReferral true shows Add referral code', (t) async {
      _tall(t);
      await t.pumpWidget(_host(const Scaffold(body: WalletTab()), [
        walletSummaryProvider.overrideWith((ref) async => const WalletSummary(referralApply: ReferralApplyState(canApply: true))),
      ]));
      await t.pump();
      await t.pump();
      expect(_add, findsOneWidget);
    });

    testWidgets('already referred: no Add referral code row at all', (t) async {
      _tall(t);
      await t.pumpWidget(_host(const Scaffold(body: WalletTab()), [
        walletSummaryProvider.overrideWith((ref) async => const WalletSummary(referralApply: _referred)),
      ]));
      await t.pump();
      await t.pump();
      expect(_add, findsNothing);
      expect(_have, findsNothing);
    });

    testWidgets('applying a valid code hides the row immediately, no restart', (t) async {
      _tall(t);
      final repo = _FakeReferralRepo(ReferralOverview.empty);
      await t.pumpWidget(_host(const Scaffold(body: WalletTab()), [
        bootstrapProvider.overrideWith((ref) => _FlagsBootstrap(ref)),
        referralRepositoryProvider.overrideWithValue(repo),
        walletSummaryProvider.overrideWith((ref) async => WalletSummary.empty),
      ]));
      await t.pump();
      await t.pump();
      expect(_add, findsOneWidget);
      await t.tap(_add);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'prc4m81');
      await t.tap(find.text('Apply Code'));
      await t.pumpAndSettle();
      expect(repo.applied, ['PRC4M81']);
      expect(_add, findsNothing);
      expect(_have, findsNothing);
    });
  });

  group('Profile setup', () {
    Future<void> pumpSetup(WidgetTester t, AccountProfile fetched) async {
      _tall(t);
      final router = GoRouter(initialLocation: '/s', routes: [
        GoRoute(path: '/s', builder: (_, __) => const ProfileSetupPage()),
        GoRoute(path: '/home', builder: (_, __) => const Scaffold(body: Text('HOME'))),
        GoRoute(path: '/student-perks', builder: (_, __) => const Scaffold(body: Text('HOME'))),
      ]);
      await t.pumpWidget(ProviderScope(
        overrides: [
          secureStoreProvider.overrideWithValue(_MemStore()),
          bootstrapProvider.overrideWith((ref) => _FlagsBootstrap(ref)),
          accountProfileRepositoryProvider.overrideWithValue(_FakeProfileRepo(fetched)),
        ],
        child: MaterialApp.router(
          theme: PrilaTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ));
      await t.pump();
      await t.pump();
    }

    testWidgets('canApplyReferral true shows the entry button', (t) async {
      await pumpSetup(t, const AccountProfile());
      expect(_have, findsOneWidget);
    });

    testWidgets('profile already has referredByCode: no button, no field', (t) async {
      await pumpSetup(t, const AccountProfile(referralApply: _referred));
      expect(_have, findsNothing);
      expect(_add, findsNothing);
      expect(find.byKey(const ValueKey('referral-field')), findsNothing);
    });
  });

  group('Refer & Earn page', () {
    ReferralOverview ov(ReferralApplyState a) => ReferralOverview(apply: a, code: 'MYCODE1', requiredTrips: 10, rewardPaise: 3000);

    Future<void> pump(WidgetTester t, ReferralApplyState a, {Locale locale = const Locale('en'), bool dark = false}) async {
      _tall(t);
      await t.pumpWidget(ProviderScope(
        overrides: [referralRepositoryProvider.overrideWithValue(_FakeReferralRepo(ov(a)))],
        child: MaterialApp(
          theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const CustomerReferralPage(),
        ),
      ));
      await t.pump();
      await t.pump();
    }

    testWidgets('referredByCode shows a read-only badge and no entry controls', (t) async {
      await pump(t, _referred);
      expect(find.byKey(const ValueKey('referral-referred-badge')), findsOneWidget);
      expect(find.text('Referred with code PRC4M81'), findsOneWidget);
      expect(_add, findsNothing);
      expect(_have, findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('no badge when not referred', (t) async {
      await pump(t, ReferralApplyState.open);
      expect(find.byKey(const ValueKey('referral-referred-badge')), findsNothing);
      expect(_add, findsNothing);
      expect(_have, findsNothing);
    });

    for (final dark in [false, true]) {
      testWidgets('badge in Telugu (${dark ? 'dark' : 'light'})', (t) async {
        await pump(t, _referred, locale: const Locale('te'), dark: dark);
        expect(find.text('PRC4M81 కోడ్‌తో రిఫర్ అయ్యారు'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });
}
