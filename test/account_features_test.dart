import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/account/presentation/account_feature_page.dart';
import 'package:customer/features/account/presentation/account_icons.dart';
import 'package:customer/l10n/app_localizations.dart';

Map<String, dynamic> item(Map<String, dynamic> over) => {
      'id': 'offers',
      'title': {'en': 'Offers', 'te': 'ఆఫర్లు'},
      ...over,
    };

AccountMenu menuOf(List<Map<String, dynamic>> items, {String layout = 'list'}) => AccountMenu.fromJson({
      'sections': [
        {'id': 's1', 'title': 'Money', 'layout': layout, 'items': items},
      ],
    });

void main() {
  group('server menu parsing is strict (payload is untrusted)', () {
    test('valid item survives with localized text and tint', () {
      final m = menuOf([item({'subtitle': 'Promos', 'tint': '#FF2D95', 'icon': 'offer', 'status': 'soon'})]);
      final i = m.sections.single.items.single;
      expect(i.title.resolve('te'), 'ఆఫర్లు');
      expect(i.title.resolve('hi'), 'Offers'); // falls back to English
      expect(i.subtitle.resolve('en'), 'Promos'); // plain string = English
      expect(i.tint, 0xFFFF2D95);
      expect(i.status, AccountItemStatus.soon);
    });

    test('bad ids, empty titles, disabled items and garbage are dropped', () {
      final m = menuOf([
        item({'id': '../../etc'}),
        item({'id': 'UPPER'}),
        item({'id': 'ok-1', 'title': ''}),
        item({'id': 'ok-2', 'enabled': false}),
        item({'id': 'ok-3'}),
      ]);
      expect(m.sections.single.items.map((e) => e.id), ['ok-3']);
      expect(AccountMenu.fromJson('nonsense').sections, isEmpty);
      expect(AccountMenu.fromJson({'sections': 'x'}).sections, isEmpty);
    });

    test('actions: only https urls, allowlisted routes and known tabs are accepted', () {
      AccountItem? one(Map<String, dynamic> action) =>
          menuOf([item({'action': action})]).sections.firstOrNull?.items.firstOrNull;

      expect(one({'type': 'url', 'value': 'https://prila.in/help'})?.action.type, AccountActionType.url);
      expect(one({'type': 'url', 'value': 'http://prila.in'}), isNull);
      expect(one({'type': 'url', 'value': 'javascript:alert(1)'}), isNull);
      expect(one({'type': 'url', 'value': 'intent://evil#Intent;end'}), isNull);
      expect(one({'type': 'url', 'value': 'https://user:pw@evil.com'}), isNull);
      expect(one({'type': 'route', 'value': '/notifications'})?.action.type, AccountActionType.route);
      expect(one({'type': 'route', 'value': '/ride/123/rate'}), isNull); // not allowlisted
      expect(one({'type': 'route', 'value': 'prila://admin'}), isNull);
      expect(one({'type': 'tab', 'value': 'wallet'})?.action.type, AccountActionType.tab);
      expect(one({'type': 'tab', 'value': '99'}), isNull);
      expect(one({'type': 'shell', 'value': 'rm -rf'}), isNull);
    });

    test('bad colour and unknown icon fall back safely; control chars and long text are cleaned', () {
      final i = menuOf([
        item({'tint': 'red; background:url(x)', 'icon': 'does-not-exist', 'title': 'A\u0000B${'x' * 500}'}),
      ]).sections.single.items.single;
      expect(i.tint, isNull);
      expect(accountIcon(i.icon), LucideIcons.layoutGrid);
      expect(i.title.resolve('en').length, lessThanOrEqualTo(60));
      expect(i.title.resolve('en').contains('\u0000'), isFalse);
    });

    test('feature flag hides an item unless the server turned it on', () {
      final s = menuOf([item({'id': 'a', 'flag': 'referrals'}), item({'id': 'b'})]).sections.single;
      expect(AccountMenu.visible(s, const {}).map((e) => e.id), ['b']);
      expect(AccountMenu.visible(s, const {'referrals': true}).map((e) => e.id), ['a', 'b']);
    });

    test('survives the bootstrap cache round trip', () {
      final m = menuOf([item({'tint': '#00A3D9', 'action': {'type': 'url', 'value': 'https://prila.in'}})]);
      final back = AccountMenu.fromJson(m.toJson());
      expect(back.sections.single.items.single.tint, 0xFF00A3D9);
      expect(back.sections.single.items.single.action.value, 'https://prila.in');
    });

    test('no `account` key (older backend) → no extra sections; present key → server owns them', () {
      expect(BootstrapConfig.fromJson({}).account.sections, isEmpty);
      expect(BootstrapConfig.fromJson({'account': {'sections': []}}).account.sections, isEmpty);
    });
  });

  const sizes = <Size>[Size(320, 480), Size(390, 844), Size(844, 390), Size(768, 1024)];
  final long = AccountItem(
    id: 'x',
    title: const LocalizedText({'en': 'A very long feature title that keeps going', 'te': 'చాలా పొడవైన ఫీచర్ శీర్షిక'}),
    subtitle: const LocalizedText({'en': 'And a long subtitle to make sure nothing overflows at all', 'te': 'ఉపశీర్షిక'}),
    body: LocalizedText({'en': 'Body text. ' * 40}),
    status: AccountItemStatus.soon,
  );

  for (final locale in const [Locale('en'), Locale('te')]) {
    testWidgets('item page renders without overflow (${locale.languageCode}, 1.3x text)', (tester) async {
      addTearDown(tester.view.reset);
      for (final size in sizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          MaterialApp(
            theme: PrilaTheme.light(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (c, child) => MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: child!),
            home: AccountItemView(item: long, onBack: () {}),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });
  }
}
