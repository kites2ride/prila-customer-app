import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/features/safety/data/sos_repository.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/features/support/presentation/login_help_sheet.dart';
import 'package:customer/l10n/app_localizations.dart';

import 'helpers/support_fakes.dart';

/// Design rules for the new SOS + Help surfaces, in Light / Dark and English / Telugu:
/// no gradients, flat 1dp borders, every action >= 48dp, nothing overflows.
void main() {
  const cfg = SupportConfig(phone: '+919876543210', whatsApp: '919876543211');

  for (final dark in [false, true]) {
    for (final lang in ['en', 'te']) {
      final name = '${dark ? 'dark' : 'light'} / $lang';

      Widget host(Widget child) => ProviderScope(
        overrides: [
          supportConfigProvider.overrideWith(() => FixedSupportConfig(cfg)),
          externalLauncherProvider.overrideWithValue(FakeLauncher()),
          sosLocatorProvider.overrideWithValue(FakeLocator(const SosLocationResult.ok(SosFix(lat: 17.4, lng: 78.4)))),
          sosRepositoryProvider.overrideWithValue(FakeSosRepository()),
          secureStoreProvider.overrideWithValue(MemSecureStore(const RiderProfile(emergencyName: 'Lakshmi', emergencyPhone: '9876543210'))),
        ],
        child: MaterialApp(
          theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
          locale: Locale(lang),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: child),
        ),
      );

      void expectFlat(WidgetTester tester) {
        for (final e in find.byType(Container).evaluate()) {
          final d = (e.widget as Container).decoration;
          if (d is BoxDecoration) expect(d.gradient, isNull);
        }
        for (final e in find.byType(DecoratedBox).evaluate()) {
          final d = (e.widget as DecoratedBox).decoration;
          if (d is BoxDecoration) expect(d.gradient, isNull);
        }
      }

      testWidgets('SOS sheet ($name): flat, 1dp error header, >=48dp actions, no overflow', (tester) async {
        tester.view.physicalSize = const Size(360, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(host(Builder(
          builder: (c) => TextButton(onPressed: () => showSosSheet(c, rideId: 'r1'), child: const Text('open')),
        )));
        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final header = tester.widget<Container>(find.byKey(const Key('sos-header')));
        final deco = header.decoration! as BoxDecoration;
        expect(deco.gradient, isNull);
        expect((deco.border! as Border).top.width, 1.0);
        expect((deco.border! as Border).top.color, (dark ? PrilaColors.dark : PrilaColors.light).dropRed);
        expectFlat(tester);

        final l10n = await AppLocalizations.delegate.load(Locale(lang));
        for (final t in [l10n.sosSendNow, l10n.sosCallEmergency('112'), l10n.sosCallSafety, l10n.sosShareLocation, l10n.sosShareWithContact('Lakshmi'), l10n.cancel]) {
          final f = find.text(t);
          expect(f, findsOneWidget, reason: t);
          final box = find.ancestor(of: f, matching: find.byWidgetPredicate((w) => w is InkWell || w is TextButton)).first;
          expect(tester.getSize(box).height, greaterThanOrEqualTo(48), reason: t);
        }
        await tester.tap(find.text(l10n.cancel));
        await tester.pump(const Duration(milliseconds: 400));
      });

      testWidgets('Login help sheet ($name): flat, >=48dp actions, no overflow', (tester) async {
        tester.view.physicalSize = const Size(360, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(host(const LoginHelpSheet()));
        await tester.pump();
        final l10n = await AppLocalizations.delegate.load(Locale(lang));
        expectFlat(tester);
        for (final t in [l10n.callSupport, l10n.whatsAppSupport]) {
          final f = find.text(t);
          expect(f, findsOneWidget, reason: t);
          final box = find.ancestor(of: f, matching: find.byType(InkWell)).first;
          expect(tester.getSize(box).height, greaterThanOrEqualTo(48), reason: t);
        }
      });
    }
  }
}
