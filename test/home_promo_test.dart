import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/ads/application/ad_providers.dart';
import 'package:customer/features/home/application/promo_dismissals.dart';
import 'package:customer/features/home/presentation/home_promo_banner.dart';
import 'package:customer/l10n/app_localizations.dart';

BootstrapConfig cfg(Map<String, dynamic> promo) => BootstrapConfig.fromJson({'promo': promo});

const img = 'https://cdn.test/promo.webp';

/// Pumps the banner with a fake image loader: `fail: true` reports a load error like a broken URL would.
Future<({List<String> taps})> pumpBanner(
  WidgetTester t, {
  String title = '',
  String subtitle = '',
  String? imageUrl,
  bool withLink = true,
  bool fail = false,
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('en'),
}) async {
  final taps = <String>[];
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        adImageBuilderProvider.overrideWithValue((url, {required onLoaded, required onError}) {
          WidgetsBinding.instance.addPostFrameCallback((_) => fail ? onError() : onLoaded());
          return SizedBox.expand(key: ValueKey('img:$url'));
        }),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light ? PrilaTheme.light() : PrilaTheme.dark(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: HomePromoBanner(
                title: title,
                subtitle: subtitle,
                imageUrl: imageUrl,
                cta: 'Book now',
                onTap: withLink ? () => taps.add('cta') : null,
                onDismiss: () => taps.add('dismiss'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump();
  await t.pump();
  return (taps: taps);
}

void main() {
  group('promo model', () {
    test('image-only promo has content; title-only too; neither → nothing', () {
      expect(cfg({'enabled': true, 'imageUrl': img}).promoHasContent, isTrue);
      expect(cfg({'enabled': true, 'title': 'Hi'}).promoHasContent, isTrue);
      expect(cfg({'enabled': true}).promoHasContent, isFalse);
      expect(cfg({'enabled': true, 'title': '   '}).promoHasContent, isFalse);
      expect(cfg({'enabled': false, 'title': 'Hi', 'imageUrl': img}).promoHasContent, isFalse);
    });

    test('only https images are used', () {
      expect(cfg({'imageUrl': 'http://cdn.test/a.png'}).promoImageUrl, isNull);
      expect(cfg({'imageUrl': 'javascript:alert(1)'}).promoImageUrl, isNull);
      expect(cfg({'imageUrl': img}).promoImageUrl, img);
      expect(cfg({'enabled': true, 'imageUrl': 'http://x.test/a.png'}).promoHasContent, isFalse);
    });

    test('key: server key first, then campaign id, then a stable content hash', () {
      expect(cfg({'key': 'abc123', 'campaignId': 'c'}).promoKey, 'abc123');
      expect(cfg({'campaignId': 'diwali'}).promoKey, 'c:diwali');
      final a = cfg({'title': 'Hi', 'imageUrl': img}).promoKey;
      expect(a, startsWith('h:'));
      expect(cfg({'title': 'Hi', 'imageUrl': img}).promoKey, a);
      expect(cfg({'title': 'Hi!', 'imageUrl': img}).promoKey, isNot(a));
      expect(cfg({'enabled': false}).promoKey, isNull);
    });

    test('frequency: known values kept, anything else falls back to once', () {
      for (final f in ['once', 'daily', 'weekly', 'every_open']) {
        expect(cfg({'frequency': f}).promoFrequency, f);
      }
      expect(cfg({'frequency': 'hourly'}).promoFrequency, 'once');
      expect(cfg({}).promoFrequency, 'once');
    });

    test('the CTA label is not repeated as the message', () {
      expect(cfg({'title': 'T', 'cta': 'Go'}).promoBody, isNull);
      expect(cfg({'title': 'T', 'body': 'Save 20%', 'cta': 'Go'}).promoBody, 'Save 20%');
    });
  });

  group('HomePromoBanner', () {
    testWidgets('image-only: just the 16:9 image, no blank title row; tapping the image opens the link', (t) async {
      final r = await pumpBanner(t, imageUrl: img);
      expect(find.byKey(const ValueKey('img:$img')), findsOneWidget);
      expect(find.byType(Text), findsNothing);
      expect(find.text('Book now'), findsNothing);
      final ratio = t.widget<AspectRatio>(find.byType(AspectRatio));
      expect(ratio.aspectRatio, closeTo(16 / 9, 0.001));
      final card = t.getSize(find.byKey(const ValueKey('home-promo-card')));
      expect(card.height, closeTo(360 / (16 / 9), 2)); // image height only (+1dp borders)
      await t.tap(find.byType(AspectRatio));
      expect(r.taps, ['cta']);
      expect(t.takeException(), isNull);
    });

    testWidgets('text + image: image on top, title, message and CTA below', (t) async {
      final r = await pumpBanner(t, title: 'Weekend offer', subtitle: 'Save 20%', imageUrl: img);
      expect(find.byKey(const ValueKey('img:$img')), findsOneWidget);
      expect(find.text('Weekend offer'), findsOneWidget);
      expect(find.text('Save 20%'), findsOneWidget);
      final imgBottom = t.getBottomLeft(find.byKey(const ValueKey('img:$img'))).dy;
      expect(t.getTopLeft(find.text('Weekend offer')).dy, greaterThan(imgBottom));
      await t.tap(find.text('Book now'));
      expect(r.taps, ['cta']);
    });

    testWidgets('text-only: no image box; CTA hidden when there is no valid link', (t) async {
      await pumpBanner(t, title: 'Ride more', withLink: false);
      expect(find.byType(AspectRatio), findsNothing);
      expect(find.text('Ride more'), findsOneWidget);
      expect(find.text('Book now'), findsNothing);
    });

    testWidgets('failed image: text+image keeps the text and drops the image silently', (t) async {
      await pumpBanner(t, title: 'Weekend offer', imageUrl: img, fail: true);
      expect(find.byType(AspectRatio), findsNothing);
      expect(find.text('Weekend offer'), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('failed image: image-only promo hides itself (never a broken box)', (t) async {
      await pumpBanner(t, imageUrl: img, fail: true);
      expect(find.byKey(const ValueKey('home-promo-card')), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('✕ is a 48dp target, labelled, and calls onDismiss', (t) async {
      final r = await pumpBanner(t, title: 'Hi', imageUrl: img);
      final x = find.byKey(const ValueKey('home-promo-dismiss'));
      expect(t.getSize(x), const Size(48, 48));
      expect(find.bySemanticsLabel('Hide this offer'), findsOneWidget);
      await t.tap(x);
      expect(r.taps, ['dismiss']);
    });

    for (final b in Brightness.values) {
      for (final loc in const [Locale('en'), Locale('te')]) {
        testWidgets('renders cleanly in ${b.name} / ${loc.languageCode}', (t) async {
          await pumpBanner(
            t,
            title: loc.languageCode == 'te' ? 'వారాంతపు ఆఫర్ — మీ మొదటి రైడ్‌పై 20% తగ్గింపు' : 'Weekend offer — 20% off your first ride',
            subtitle: 'Valid till Sunday',
            imageUrl: img,
            brightness: b,
            locale: loc,
          );
          expect(t.takeException(), isNull);
          expect(find.byKey(const ValueKey('home-promo-card')), findsOneWidget);
        });
      }
    }
  });

  group('PromoDismissals (frequency capping)', () {
    late DateTime now;
    PromoDismissals make() => PromoDismissals(clock: () => now);

    Future<PromoDismissals> loaded() async {
      final d = make();
      for (var i = 0; i < 20 && d.loading; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(d.loading, isFalse);
      return d;
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime(2026, 12, 26, 12);
    });

    test('nothing dismissed: visible for every frequency', () async {
      final d = await loaded();
      for (final f in ['once', 'daily', 'weekly', 'every_open']) {
        expect(d.isHidden('k1', f), isFalse);
      }
    });

    test('once: hidden for good after ✕, also after an app restart', () async {
      final d = await loaded();
      await d.dismiss('k1', 'once');
      expect(d.isHidden('k1', 'once'), isTrue);
      now = now.add(const Duration(days: 365));
      final restarted = await loaded();
      expect(restarted.isHidden('k1', 'once'), isTrue);
    });

    test('once: tapping the button uses it up; for daily/weekly a tap does not', () async {
      final d = await loaded();
      await d.acted('k1', 'once');
      await d.acted('k2', 'daily');
      await d.acted('k3', 'weekly');
      expect(d.isHidden('k1', 'once'), isTrue);
      expect(d.isHidden('k2', 'daily'), isFalse);
      expect(d.isHidden('k3', 'weekly'), isFalse);
    });

    test('daily: hidden for 24 hours after ✕, then back', () async {
      final d = await loaded();
      await d.dismiss('k1', 'daily');
      now = now.add(const Duration(hours: 23, minutes: 59));
      expect((await loaded()).isHidden('k1', 'daily'), isTrue);
      now = now.add(const Duration(minutes: 2));
      expect((await loaded()).isHidden('k1', 'daily'), isFalse);
    });

    test('weekly: hidden for 7 days after ✕, then back', () async {
      final d = await loaded();
      await d.dismiss('k1', 'weekly');
      now = now.add(const Duration(days: 6, hours: 23));
      expect((await loaded()).isHidden('k1', 'weekly'), isTrue);
      now = now.add(const Duration(hours: 2));
      expect((await loaded()).isHidden('k1', 'weekly'), isFalse);
    });

    test('every_open: ✕ hides it for this session only (nothing saved)', () async {
      final d = await loaded();
      await d.dismiss('k1', 'every_open');
      expect(d.isHidden('k1', 'every_open'), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(PromoDismissals.prefsKey), isNull);
      expect((await loaded()).isHidden('k1', 'every_open'), isFalse);
    });

    test('an edited / replaced promo (new key) is visible again', () async {
      final d = await loaded();
      await d.dismiss('old-key', 'once');
      expect((await loaded()).isHidden('new-key', 'once'), isFalse);
    });

    test('a corrupt store never crashes and starts clean', () async {
      SharedPreferences.setMockInitialValues({PromoDismissals.prefsKey: '{not json'});
      final d = await loaded();
      expect(d.isHidden('k1', 'once'), isFalse);
    });

    test('keeps at most 20 keys, dropping the oldest', () async {
      final d = await loaded();
      for (var i = 0; i < 25; i++) {
        now = now.add(const Duration(minutes: 1));
        await d.dismiss('k$i', 'once');
      }
      final saved = jsonDecode((await SharedPreferences.getInstance()).getString(PromoDismissals.prefsKey)!) as Map;
      expect(saved.length, 20);
      expect(saved.containsKey('k0'), isFalse);
      expect(saved.containsKey('k24'), isTrue);
    });
  });
}
