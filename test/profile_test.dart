import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';
import 'package:customer/features/profile/presentation/profile_page.dart';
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

Widget host(_MemStore store, {Locale locale = const Locale('en'), WalletSummary? summary}) => ProviderScope(
      overrides: [
        secureStoreProvider.overrideWithValue(store),
        riderPhoneProvider.overrideWith((ref) async => '9876543210'),
        walletSummaryProvider.overrideWith((ref) async => summary ?? WalletSummary.empty),
      ],
      child: MaterialApp(
        theme: PrilaTheme.light(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (c, w) => MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: w!),
        home: const ProfilePage(),
      ),
    );

void main() {
  group('profile validation', () {
    test('names', () {
      expect(RiderProfile.cleanName('  Sai   Krishna '), 'Sai Krishna');
      expect(RiderProfile.cleanName('A'), isNull);
      expect(RiderProfile.cleanName('x' * 61), isNull);
      expect(RiderProfile.cleanName(42), isNull);
    });
    test('emails', () {
      expect(RiderProfile.cleanEmail(' a.b+c@example.co.in '), 'a.b+c@example.co.in');
      for (final bad in ['a@b', 'a b@c.com', '@c.com', 'a@.com', 'plain']) {
        expect(RiderProfile.cleanEmail(bad), isNull, reason: bad);
      }
    });
    test('phones', () {
      expect(RiderProfile.cleanPhone('98765 43210'), '9876543210');
      expect(RiderProfile.cleanPhone('+91 98765-43210'), '9876543210');
      expect(RiderProfile.cleanPhone('1234567890'), isNull);
      expect(RiderProfile.cleanPhone('98765'), isNull);
    });
    test('dob must be 13-110 years old', () {
      final now = DateTime(2026, 11, 21);
      expect(RiderProfile.cleanDob(DateTime(2000, 5, 1), now: now), DateTime(2000, 5, 1));
      expect(RiderProfile.cleanDob(DateTime(2020, 1, 1), now: now), isNull);
      expect(RiderProfile.cleanDob(DateTime(1900, 1, 1), now: now), isNull);
      expect(RiderProfile.cleanDob('nonsense', now: now), isNull);
    });
    test('corrupt storage becomes an empty profile', () {
      expect(RiderProfile.decode('{not json'), RiderProfile.empty);
      expect(RiderProfile.decode('[1,2]'), RiderProfile.empty);
      final p = RiderProfile.fromJson({'emergencyName': 'Mom', 'emergencyPhone': 'bad', 'gender': 'zzz'});
      expect(p.emergencyPhone, isNull);
      expect(p.emergencyName, isNull); // a name without a valid phone is dropped
      expect(p.gender, isNull);
    });
    test('round trip', () {
      final p = RiderProfile(name: 'Sai', email: 'a@b.com', gender: Gender.male, dob: DateTime(1999, 2, 3), emergencyName: 'Mom', emergencyPhone: '9876543210');
      final q = RiderProfile.decode(p.encode());
      expect(q.name, 'Sai');
      expect(q.gender, Gender.male);
      expect(q.dob, DateTime(1999, 2, 3));
      expect(q.emergencyPhone, '9876543210');
    });
    test('memberSince only from a sane server date', () {
      expect(WalletSummary.fromJson({'rider': {'createdAt': '2025-11-03T10:00:00Z'}}).memberSince, isNotNull);
      expect(WalletSummary.fromJson({'rider': {'createdAt': '1970-01-01T00:00:00Z'}}).memberSince, isNull);
      expect(WalletSummary.fromJson({'rider': {'createdAt': 'x'}}).memberSince, isNull);
    });
  });

  for (final locale in const [Locale('en'), Locale('te')]) {
    testWidgets('profile renders without overflow (${locale.languageCode}, 1.3x text)', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(_MemStore(), locale: locale));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('required fields show Required; emergency contact saves and persists', (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _MemStore();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(2)); // DOB + emergency
    expect(find.text('+91 9876543210'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Mom');
    await tester.enterText(find.byType(TextField).at(1), '12345');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '9123456789');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Mom · +91 9123456789'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(store.data[SecureStore.riderProfileKey], contains('9123456789'));
  });

  testWidgets('invalid email is rejected, valid one saved; gender locks once set', (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(_MemStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Email'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'nope');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'sai@example.com');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('sai@example.com'), findsOneWidget);

    await tester.tap(find.text('Gender'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Female'));
    await tester.pumpAndSettle();
    expect(find.text('Female'), findsOneWidget);
    await tester.tap(find.text('Gender'));
    await tester.pumpAndSettle();
    expect(find.text('Select gender'), findsNothing);
  });
}
