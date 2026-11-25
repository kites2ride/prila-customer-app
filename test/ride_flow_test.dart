import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/rides/domain/fare_boost.dart';
import 'package:customer/features/rides/domain/rating_tags.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/rate_ride_page.dart';
import 'package:customer/features/rides/presentation/ride_complete_view.dart';
import 'package:customer/features/rides/presentation/ride_tracking_page.dart';
import 'package:customer/l10n/app_localizations.dart';

Widget host(
  Widget child, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) => ProviderScope(
  child: MaterialApp(
    theme: brightness == Brightness.light
        ? PrilaTheme.light()
        : PrilaTheme.dark(),
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (c, w) => MediaQuery.withClampedTextScaling(
      minScaleFactor: 1.3,
      maxScaleFactor: 1.3,
      child: w!,
    ),
    home: child,
  ),
);

/// Server-shaped ride: 25.00 + 10.00 + 4.00 = 39.00 trip, 15.00 promo, 1.00 platform fee → 25.00 to pay.
Map<String, dynamic> ride({
  int discount = 1500,
  String method = 'cash',
  String status = 'completed',
  String payment = 'unpaid',
}) => {
  'status': status,
  'paymentMethod': method,
  'paymentStatus': payment,
  'fare': {
    'baseFarePaise': 2500,
    'distancePaise': 1000,
    'timePaise': 400,
    'discountPaise': discount,
    'couponCode': discount > 0 ? 'PRILA15' : null,
    'platformFeePaise': 100,
    'totalPaise': 2500 + 1000 + 400 - discount + 100,
  },
};

void main() {
  group('money helpers', () {
    test('inrExact: whole rupees without decimals, paise with two', () {
      expect(inrExact(2500), '₹25');
      expect(inrExact(2550), '₹25.50');
      expect(inrExact(0), '₹0');
      expect(inrExact(null), '₹0');
      expect(inrExact(-50), '₹0');
    });
  });

  group('completion screen', () {
    testWidgets('shows the amount to pay, how to pay it, and the promo story', (
      t,
    ) async {
      await t.pumpWidget(
        host(RideCompleteView(ride: ride(), onRate: () {}, onDone: () {})),
      );
      await t.pump();
      expect(
        find.text('₹25'),
        findsOneWidget,
      ); // the one big number: server total, net of promo
      expect(find.text('Pay ₹25 in cash'), findsOneWidget);
      expect(find.text('Prila covered ₹15 with your promo'), findsOneWidget);
      expect(find.text('Promo discount · PRILA15'), findsOneWidget);
      expect(find.text('− ₹15.00'), findsOneWidget);
      expect(find.text('Rate ride'), findsOneWidget);
    });

    testWidgets('UPI trips say "by UPI"; already-paid trips say "Paid"', (
      t,
    ) async {
      await t.pumpWidget(
        host(
          RideCompleteView(
            ride: ride(method: 'upi'),
            onRate: () {},
            onDone: () {},
          ),
        ),
      );
      await t.pump();
      expect(find.text('Pay ₹25 by UPI'), findsOneWidget);

      await t.pumpWidget(
        host(
          RideCompleteView(
            ride: ride(status: 'paid', payment: 'paid'),
            onRate: () {},
            onDone: () {},
          ),
        ),
      );
      await t.pump();
      expect(find.text('Paid ₹25'), findsOneWidget);
      expect(find.textContaining('Pay ₹'), findsNothing);
    });

    testWidgets('no promo → no promo banner; already rated → no Rate button', (
      t,
    ) async {
      await t.pumpWidget(
        host(
          RideCompleteView(
            ride: ride(discount: 0),
            onRate: null,
            onDone: () {},
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining('Prila covered'), findsNothing);
      expect(find.text('Rate ride'), findsNothing);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('₹40'), findsOneWidget); // 25 + 10 + 4 + 1 platform fee
    });

    testWidgets('buttons call back', (t) async {
      var rated = 0, done = 0;
      await t.pumpWidget(
        host(
          RideCompleteView(
            ride: ride(),
            onRate: () => rated++,
            onDone: () => done++,
          ),
        ),
      );
      await t.pump();
      await t.tap(find.text('Rate ride'));
      await t.tap(find.text('Done'));
      expect((rated, done), (1, 1));
    });

    for (final locale in const [Locale('en'), Locale('te')]) {
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(844, 390),
        Size(768, 1024),
      ]) {
        for (final b in Brightness.values) {
          testWidgets(
            'renders without overflow (${locale.languageCode}, $size, ${b.name}, 1.3x text)',
            (t) async {
              t.view.physicalSize = size;
              t.view.devicePixelRatio = 1;
              addTearDown(t.view.reset);
              await t.pumpWidget(
                host(
                  RideCompleteView(ride: ride(), onRate: () {}, onDone: () {}),
                  locale: locale,
                  brightness: b,
                ),
              );
              await t.pump();
              expect(t.takeException(), isNull);
            },
          );
        }
      }
    }
  });

  group('rating chips', () {
    test('4-5 stars → what went well; 1-3 → what went wrong', () {
      expect(ratingTagsFor(5), positiveRatingTags);
      expect(ratingTagsFor(4), positiveRatingTags);
      expect(ratingTagsFor(3), negativeRatingTags);
      expect(ratingTagsFor(1), negativeRatingTags);
      expect(negativeRatingTags, contains('asked_extra_money'));
    });

    test('changing the stars drops chips that no longer apply', () {
      expect(keepApplicableTags({'polite', 'safe'}, 2), isEmpty);
      expect(keepApplicableTags({'rude'}, 2), {'rude'});
      expect(keepApplicableTags({'rude', 'late'}, 5), isEmpty);
    });

    testWidgets('tapping a low star swaps to the negative chips', (t) async {
      await t.pumpWidget(host(const RateRidePage(rideId: 'r1')));
      await t.pump();
      expect(find.text('What went well?'), findsOneWidget);
      expect(find.text('Safe driving'), findsOneWidget);

      await t.tap(find.byType(IconButton).at(1)); // 2 stars
      await t.pump();
      expect(find.text('What went wrong?'), findsOneWidget);
      expect(find.text('Asked extra money'), findsOneWidget);
      expect(find.text('Unsafe driving'), findsOneWidget);
      expect(find.text('Safe driving'), findsNothing);

      // A chosen negative chip is cleared when the rider goes back to 5 stars.
      await t.tap(find.text('Rude'));
      await t.pump();
      await t.tap(find.byType(IconButton).at(4)); // 5 stars
      await t.pump();
      expect(find.text('Rude'), findsNothing);
      expect(find.text('Polite'), findsOneWidget);
    });

    testWidgets('chips are translated into Telugu', (t) async {
      await t.pumpWidget(
        host(const RateRidePage(rideId: 'r1'), locale: const Locale('te')),
      );
      await t.pump();
      expect(find.text('సురక్షిత డ్రైవింగ్'), findsOneWidget);
      expect(find.text('safe'), findsNothing); // never the raw key
    });
  });

  group('searching panel', () {
    RidePanel panel({
      DateTime? expires,
      String? message,
      bool searching = true,
    }) => RidePanel(
      statusLabel: searching ? 'Finding a pilot…' : 'No pilots nearby',
      etaText: null,
      isSearching: searching,
      message: message,
      reassigned: false,
      otp: null,
      fare: const {'totalPaise': 3700},
      fareText: '₹37',
      payAt: null,
      shakti: false,
      pilot: null,
      pickup: 'Huzurabad',
      drop: 'Police Station',
      actions: const [],
    );

    testWidgets('no-pilots state shows the calm explanation', (t) async {
      await t.pumpWidget(
        host(
          panel(
            searching: false,
            message:
                'All nearby pilots are busy right now. Try again in a moment.',
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining('busy right now'), findsOneWidget);
    });
  });

  group('fare boost (raise the fare when no pilot accepts)', () {
    test(
      'options are extra amounts that shrink as the total nears the cap',
      () {
        expect(boostOptions(currentPaise: 0, stepPaise: 1000, maxPaise: 5000), [
          1000,
          2000,
          3000,
          4000,
          5000,
        ]);
        expect(
          boostOptions(currentPaise: 2000, stepPaise: 1000, maxPaise: 5000),
          [1000, 2000, 3000],
        );
        expect(
          boostOptions(currentPaise: 4000, stepPaise: 1000, maxPaise: 5000),
          [1000],
        );
      },
    );

    test(
      'nothing to offer when off, at the cap, or the numbers are nonsense',
      () {
        expect(
          boostOptions(currentPaise: 5000, stepPaise: 1000, maxPaise: 5000),
          isEmpty,
        ); // at the cap
        expect(
          boostOptions(currentPaise: 0, stepPaise: 1000, maxPaise: 0),
          isEmpty,
        ); // switched off
        expect(
          boostOptions(currentPaise: 0, stepPaise: 0, maxPaise: 5000),
          isEmpty,
        );
        expect(
          boostOptions(currentPaise: 4500, stepPaise: 1000, maxPaise: 5000),
          isEmpty,
        ); // less than one step left
        expect(
          boostOptions(currentPaise: -300, stepPaise: 1000, maxPaise: 2000),
          [1000, 2000],
        ); // never trusts a negative
      },
    );

    test('never more than five buttons, even with a tiny step', () {
      expect(boostOptions(currentPaise: 0, stepPaise: 100, maxPaise: 5000), [
        100,
        200,
        300,
        400,
        500,
      ]);
    });

    test('the server step and cap arrive through bootstrap; a server without them means "off"', () {
      final on = BootstrapConfig.fromJson({
        'matchingHints': {'boostStepPaise': 1000, 'boostMaxPaise': 5000},
      });
      expect((on.boostStepPaise, on.boostMaxPaise), (1000, 5000));
      final off = BootstrapConfig.fromJson({});
      expect(off.boostMaxPaise, 0);
      expect(
        boostOptions(
          currentPaise: 0,
          stepPaise: off.boostStepPaise,
          maxPaise: off.boostMaxPaise,
        ),
        isEmpty,
      );
      final junk = BootstrapConfig.fromJson({
        'matchingHints': {'boostStepPaise': 'x', 'boostMaxPaise': -5},
      });
      expect((junk.boostStepPaise, junk.boostMaxPaise), (1000, 0));
    });

    testWidgets('shows +₹10 … +₹50 and reports which one was tapped', (
      t,
    ) async {
      final picked = <int>[];
      await t.pumpWidget(
        host(
          BoostBar(
            options: const [1000, 2000, 3000, 4000, 5000],
            busy: false,
            onPick: picked.add,
          ),
        ),
      );
      await t.pump();
      expect(
        find.text('Raise your fare to find a pilot faster'),
        findsOneWidget,
      );
      expect(
        find.text('The extra goes straight to your pilot.'),
        findsOneWidget,
      );
      for (final label in ['+₹10', '+₹20', '+₹30', '+₹40', '+₹50']) {
        expect(find.text(label), findsOneWidget);
      }
      await t.tap(find.text('+₹30'));
      expect(picked, [3000]);
    });

    testWidgets(
      'buttons do nothing while a request is in flight (no double charge by double tap)',
      (t) async {
        final picked = <int>[];
        await t.pumpWidget(
          host(
            BoostBar(
              options: const [1000, 2000],
              busy: true,
              onPick: picked.add,
            ),
          ),
        );
        await t.pump();
        await t.tap(find.text('+₹10'));
        expect(picked, isEmpty);
      },
    );

    for (final locale in const [Locale('en'), Locale('te')]) {
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(844, 390),
      ]) {
        testWidgets(
          'boost bar renders without overflow (${locale.languageCode}, $size, 1.3x text)',
          (t) async {
            t.view.physicalSize = size;
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            await t.pumpWidget(
              host(
                SingleChildScrollView(
                  child: BoostBar(
                    options: const [1000, 2000, 3000, 4000, 5000],
                    busy: false,
                    onPick: (_) {},
                  ),
                ),
                locale: locale,
              ),
            );
            await t.pump();
            expect(t.takeException(), isNull);
          },
        );
      }
    }

    test(
      'the boost is its own fare line, between the trip charges and the promo',
      () {
        final lines = fareLines({
          'baseFarePaise': 2500,
          'boostPaise': 2000,
          'discountPaise': 500,
          'platformFeePaise': 100,
        });
        expect(lines.map((l) => l.kind), [
          FareLineKind.base,
          FareLineKind.boost,
          FareLineKind.discount,
          FareLineKind.platform,
        ]);
        expect(
          fareLines({'baseFarePaise': 2500, 'boostPaise': 0})
              .map((l) => l.kind),
          [FareLineKind.base],
        ); // no boost → no line
      },
    );

    testWidgets(
      'the completion screen itemises the boost and pays the new total',
      (t) async {
        final r = ride(discount: 0);
        (r['fare'] as Map)['boostPaise'] = 2000;
        (r['fare'] as Map)['totalPaise'] =
            4200 + 2000; // server total already includes the boost
        await t.pumpWidget(
          host(RideCompleteView(ride: r, onRate: () {}, onDone: () {})),
        );
        await t.pump();
        expect(find.text('Fare boost'), findsOneWidget);
        expect(find.text('₹20.00'), findsOneWidget);
        expect(find.text('₹62'), findsOneWidget);
      },
    );
  });
}
