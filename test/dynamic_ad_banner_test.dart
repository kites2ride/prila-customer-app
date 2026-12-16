import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/dynamic_ad_banner.dart';
import 'package:customer/features/ads/application/ad_providers.dart';
import 'package:customer/features/ads/data/ads_repository.dart';
import 'package:customer/features/ads/domain/ad_banner.dart';
import 'package:customer/l10n/app_localizations.dart';

class _FakeRepo extends AdsRepository {
  _FakeRepo(this.result, {this.throws = false}) : super(Dio());
  final List<AdBanner> result;
  final bool throws;
  final impressions = <String>[];
  final clicks = <String>[];

  @override
  Future<List<AdBanner>> fetchActive(AdSlot slot, {String? district, String lang = 'en'}) async {
    if (throws) throw Exception('network down');
    return result.where((a) => a.slot == slot).toList();
  }

  @override
  void trackImpression(String adId) => impressions.add(adId);
  @override
  void trackClick(String adId) => clicks.add(adId);
}

AdBanner ad(AdSlot slot, {String? te, String id = 'a1'}) =>
    AdBanner(id: id, title: 'Sale', slot: slot, imageUrlEn: 'https://cdn.test/en.webp', imageUrlTe: te);

Future<_FakeRepo> pump(
  WidgetTester t,
  Widget banner,
  List<AdBanner> ads, {
  Locale locale = const Locale('en'),
  bool throws = false,
  Brightness brightness = Brightness.light,
}) async {
  final repo = _FakeRepo(ads, throws: throws);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        adsRepositoryProvider.overrideWithValue(repo),
        adImageBuilderProvider.overrideWithValue(
          (url, {required onLoaded, required onError}) {
            WidgetsBinding.instance.addPostFrameCallback((_) => onLoaded());
            return SizedBox.expand(key: ValueKey('img:$url'));
          },
        ),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light ? PrilaTheme.light() : PrilaTheme.dark(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: Center(child: SizedBox(width: 320, child: banner))),
      ),
    ),
  );
  await t.pump();
  await t.pump();
  return repo;
}

void main() {
  group('aspect ratio per slot', () {
    for (final s in AdSlot.values) {
      testWidgets('${s.wire} renders at ${s.isSlim ? '16:5' : '16:9'}', (t) async {
        await pump(t, DynamicAdBanner(slot: s, district: 'warangal'), [ad(s)]);
        final box = t.widget<AspectRatio>(find.byType(AspectRatio));
        expect(box.aspectRatio, s.isSlim ? 16 / 5 : 16 / 9);
        final size = t.getSize(find.byType(AspectRatio));
        expect(size.width / size.height, closeTo(s.isSlim ? 3.2 : 16 / 9, 0.01));
      });
    }
  });

  group('language', () {
    testWidgets('Telugu locale uses imageUrlTe when present', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), [ad(AdSlot.homeBanner, te: 'https://cdn.test/te.webp')],
          locale: const Locale('te'));
      expect(find.byKey(const ValueKey('img:https://cdn.test/te.webp')), findsOneWidget);
    });

    testWidgets('Telugu locale falls back to English when imageUrlTe is null', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), [ad(AdSlot.homeBanner)], locale: const Locale('te'));
      expect(find.byKey(const ValueKey('img:https://cdn.test/en.webp')), findsOneWidget);
    });

    testWidgets('English locale ignores imageUrlTe', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), [ad(AdSlot.homeBanner, te: 'https://cdn.test/te.webp')]);
      expect(find.byKey(const ValueKey('img:https://cdn.test/en.webp')), findsOneWidget);
    });

    testWidgets('Sponsored badge is localized', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), [ad(AdSlot.homeBanner)]);
      expect(find.text('Sponsored'), findsOneWidget);
      await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), [ad(AdSlot.homeBanner)], locale: const Locale('te'));
      expect(find.text('ప్రాయోజిత'), findsOneWidget);
    });
  });

  group('silent collapse', () {
    testWidgets('no ads → SizedBox.shrink, no text', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), const []);
      expect(find.byType(AspectRatio), findsNothing);
      expect(find.text('Sponsored'), findsNothing);
      expect(t.getSize(find.byType(DynamicAdBanner)).height, 0);
    });

    testWidgets('API failure → collapses without error', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.activeRide), const [], throws: true);
      expect(find.byType(AspectRatio), findsNothing);
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(DynamicAdBanner)).height, 0);
    });

    testWidgets('image load error → collapses', (t) async {
      final repo = _FakeRepo([ad(AdSlot.homeBanner)]);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            adsRepositoryProvider.overrideWithValue(repo),
            adImageBuilderProvider.overrideWithValue((url, {required onLoaded, required onError}) {
              WidgetsBinding.instance.addPostFrameCallback((_) => onError());
              return const SizedBox.shrink();
            }),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: DynamicAdBanner(slot: AdSlot.homeBanner)),
          ),
        ),
      );
      await t.pump();
      await t.pump();
      expect(find.byType(AspectRatio), findsNothing);
      expect(repo.impressions, isEmpty);
    });
  });

  group('tracking and dismissal', () {
    testWidgets('impression fires once; tap records a click', (t) async {
      final repo = await pump(t, const DynamicAdBanner(slot: AdSlot.homeBanner), [ad(AdSlot.homeBanner)]);
      await t.pump();
      await t.pump();
      expect(repo.impressions, ['a1']);
      await t.tap(find.byType(GestureDetector).first);
      await t.pump();
      expect(repo.clicks, ['a1']);
    });

    testWidgets('dismiss button only when dismissible, and it hides the banner', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.activeRide), [ad(AdSlot.activeRide)]);
      expect(find.bySemanticsLabel('Dismiss ad'), findsNothing);
      await pump(t, const DynamicAdBanner(slot: AdSlot.activeRide, dismissible: true), [ad(AdSlot.activeRide)]);
      await t.tap(find.bySemanticsLabel('Dismiss ad'));
      await t.pump();
      expect(find.byType(AspectRatio), findsNothing);
    });

    testWidgets('renders in dark mode', (t) async {
      await pump(t, const DynamicAdBanner(slot: AdSlot.postRide), [ad(AdSlot.postRide)], brightness: Brightness.dark);
      expect(find.byType(AspectRatio), findsOneWidget);
    });
  });

  group('AdsRepository', () {
    test('parses, drops invalid entries', () {
      expect(AdBanner.tryParse({'id': 'x', 'slot': 'HOME_BANNER', 'imageUrl': 'https://a/b.webp', 'ctaType': 'CALL', 'ctaValue': 'tel:+911'})?.ctaType,
          AdCtaType.call);
      expect(AdBanner.tryParse({'id': 'x', 'slot': 'NOPE', 'imageUrl': 'https://a'}), isNull);
      expect(AdBanner.tryParse({'slot': 'HOME_BANNER', 'imageUrl': 'https://a'}), isNull);
    });
  });
}
