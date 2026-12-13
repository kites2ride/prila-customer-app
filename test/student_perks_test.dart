import 'package:customer/core/motion/prila_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/student/application/student_prompt.dart';
import 'package:customer/features/student/domain/perk_slide.dart';
import 'package:customer/features/student/presentation/student_perks_carousel.dart';
import 'package:customer/features/student/presentation/student_perks_showcase_page.dart';
import 'package:customer/l10n/app_localizations.dart';

void main() {
  motionTests();
  group('shouldShowStudentShowcase', () {
    final now = DateTime(2026, 12, 5);
    final dob20 = DateTime(2006, 1, 1);
    bool show({bool enabled = true, int maxAge = 24, DateTime? dob, String status = 'none', bool seen = false}) =>
        shouldShowStudentShowcase(
          enabled: enabled,
          maxAge: maxAge,
          dob: dob ?? dob20,
          studentStatus: status,
          seen: seen,
          now: now,
        );

    test('shows once for a young unverified rider', () => expect(show(), isTrue));
    test('hidden when seen, off, or too old', () {
      expect(show(seen: true), isFalse);
      expect(show(enabled: false), isFalse);
      expect(show(maxAge: 20), isFalse);
    });
    test('hidden for pending / approved, shown for rejected / expired / none', () {
      expect(show(status: 'pending'), isFalse);
      expect(show(status: 'approved'), isFalse);
      for (final s in ['none', 'rejected', 'expired']) {
        expect(show(status: s), isTrue);
      }
    });
  });

  group('parsePerkSlides', () {
    test('keeps valid slides, drops bad ones, allows only https images', () {
      final out = parsePerkSlides([
        {'key': 'free_ride', 'title': 'A', 'subtitle': 'B', 'imageUrl': 'https://x.test/a.png'},
        {'key': 'commute', 'title': 'C', 'subtitle': 'D', 'imageUrl': 'http://x.test/a.png'},
        {'key': 'nope', 'title': 'E', 'subtitle': 'F'},
        {'key': 'quick_verify', 'title': '', 'subtitle': 'F'},
      ]);
      expect(out.map((s) => s.key), [PerkKey.freeRide, PerkKey.commute]);
      expect(out[0].imageUrl, 'https://x.test/a.png');
      expect(out[1].imageUrl, isNull);
    });
    test('garbage input gives an empty list (callers fall back to defaults)', () {
      expect(parsePerkSlides(null), isEmpty);
      expect(parsePerkSlides('x'), isEmpty);
    });
  });

  const sizes = <String, Size>{'small phone': Size(320, 568), 'tiny phone': Size(320, 480), 'phone': Size(390, 844)};
  for (final dark in [false, true]) {
    for (final e in sizes.entries) {
      testWidgets('showcase renders all slides without overflow (${dark ? 'dark' : 'light'}, ${e.key}, 1.3x text)', (
        tester,
      ) async {
        tester.view.physicalSize = e.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              builder: (c, child) =>
                  MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: child!),
              home: const StudentPerksShowcasePage(),
            ),
          ),
        );
        await tester.pump();

        for (var i = 0; i < defaultPerkSlides.length; i++) {
          expect(find.text(defaultPerkSlides[i].title), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (i < defaultPerkSlides.length - 1) {
            await tester.drag(find.byType(PageView), const Offset(-400, 0));
            await tester.pumpAndSettle();
          }
        }
        expect(find.text('Upload College ID'), findsOneWidget);
        expect(find.text('Skip for now'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('auto-advances every 4s and stops after a manual swipe', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PrilaTheme.light(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const Scaffold(body: StudentPerksCarousel(slides: defaultPerkSlides)),
      ),
    );
    expect(find.text(defaultPerkSlides[0].title), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text(defaultPerkSlides[1].title), findsOneWidget);

    // Swipe back by hand: auto-advance must not pull the rider forward again.
    await tester.drag(find.byType(PageView), const Offset(700, 0));
    await tester.pumpAndSettle();
    expect(find.text(defaultPerkSlides[0].title), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text(defaultPerkSlides[0].title), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('compact header inside a list renders without overflow (${dark ? 'dark' : 'light'}, small phone)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? PrilaTheme.dark() : PrilaTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (c, child) =>
              MediaQuery.withClampedTextScaling(minScaleFactor: 1.3, maxScaleFactor: 1.3, child: child!),
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: const [StudentPerksCarousel(slides: defaultPerkSlides, showDots: true)],
            ),
          ),
        ),
      );
      await tester.pump();
      for (var i = 0; i < defaultPerkSlides.length - 1; i++) {
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  }
}

void motionTests() {
  testWidgets('entrance runs fast, and reduce-motion shows the widget untouched', (tester) async {
    PrilaMotion.enabled = true;
    addTearDown(() => PrilaMotion.enabled = false);

    Widget host({bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Builder(builder: (c) => const Text('row').prilaEnter(c)),
      ),
    );
    final fades = find.ancestor(of: find.text('row'), matching: find.byType(FadeTransition));

    await tester.pumpWidget(host(reduce: true));
    final baseline = tester.widgetList(fades).length; // route transition only

    await tester.pumpWidget(host());
    await tester.pump(const Duration(milliseconds: 1));
    expect(tester.widgetList(fades).length, baseline + 1);
    final fade = tester.widget<FadeTransition>(fades.first);
    expect(fade.opacity.value, lessThan(1));
    await tester.pump(PrilaMotion.slow);
    expect(tester.widget<FadeTransition>(fades.first).opacity.value, 1);
  });
}
