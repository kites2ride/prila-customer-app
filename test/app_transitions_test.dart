import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/ui/app_transitions.dart';

Widget _app({required Widget home, bool reduce = false, TargetPlatform platform = TargetPlatform.android}) => MaterialApp(
      theme: PrilaTheme.light().copyWith(platform: platform),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: child!,
      ),
      home: home,
    );

/// Counts its own builds and keeps a counter in State, to prove a tab is kept alive.
class _Counter extends StatefulWidget {
  const _Counter(this.label);
  final String label;
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => setState(() => taps++),
        child: Text('${widget.label}:$taps'),
      );
}

void main() {
  group('timing spec', () {
    test('snappy, ease-out, no bounce', () {
      expect(AppMotion.pushIn.inMilliseconds, inInclusiveRange(220, 260));
      expect(AppMotion.pushOut.inMilliseconds, inInclusiveRange(180, 210));
      expect(AppMotion.modalIn.inMilliseconds, inInclusiveRange(220, 260));
      expect(AppMotion.modalOut.inMilliseconds, inInclusiveRange(180, 210));
      expect(AppMotion.tab.inMilliseconds, inInclusiveRange(140, 180));
      expect(AppMotion.status.inMilliseconds, inInclusiveRange(180, 220));
      expect(AppMotion.dialogIn.inMilliseconds, 180);
      expect(AppMotion.dialogScale, 0.96);
      expect(AppMotion.swap.inMilliseconds, 180);
      expect(AppMotion.statusRise, inInclusiveRange(8, 10));
      expect(AppMotion.pushSlide, inInclusiveRange(0.06, 0.10));
      expect(AppMotion.curve, Curves.easeOutCubic);
    });

    test('theme push builders use the spec durations on Android and iOS', () {
      const a = PrilaAndroidPageTransitionsBuilder();
      const i = PrilaCupertinoPageTransitionsBuilder();
      expect(a.transitionDuration, AppMotion.pushIn);
      expect(a.reverseTransitionDuration, AppMotion.pushOut);
      expect(i.transitionDuration.inMilliseconds, inInclusiveRange(220, 260));
      expect(i.reverseTransitionDuration.inMilliseconds, inInclusiveRange(180, 210));
      expect(PrilaTheme.light().pageTransitionsTheme.builders[TargetPlatform.android], isA<PrilaAndroidPageTransitionsBuilder>());
      expect(PrilaTheme.dark().pageTransitionsTheme.builders[TargetPlatform.iOS], isA<PrilaCupertinoPageTransitionsBuilder>());
    });
  });

  group('push route (Android)', () {
    testWidgets('slides + fades in over 240 ms, back over 200 ms', (t) async {
      await t.pumpWidget(_app(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('NEXT')))),
            child: const Text('go'),
          ),
        ),
      ));
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final mid = t.getTopLeft(find.text('NEXT')).dx;
      expect(mid, greaterThan(0)); // still sliding in from the right
      expect(mid, lessThan(800 * AppMotion.pushSlide)); // subtle: within the 8% travel
      await t.pump(const Duration(milliseconds: 150));
      expect(t.getTopLeft(find.text('NEXT')).dx, 0);
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 210));
      expect(find.text('NEXT'), findsNothing);
    });

    testWidgets('reduce-motion: the new page is in place on the first frame', (t) async {
      await t.pumpWidget(_app(
        reduce: true,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('NEXT')))),
            child: const Text('go'),
          ),
        ),
      ));
      await t.tap(find.text('go'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 1));
      expect(t.getTopLeft(find.text('NEXT')).dx, 0);
    });
  });

  group('go_router pages', () {
    GoRouter router(Page<void> Function(GoRouterState) page) => GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('HOME'))),
            GoRoute(path: '/x', pageBuilder: (_, s) => page(s)),
          ],
        );

    testWidgets('map screens fade only: no slide or scale ever wraps the page', (t) async {
      final r = router((s) => AppTransitions.fadePage(state: s, child: const Scaffold(body: Text('MAP'))));
      await t.pumpWidget(MaterialApp.router(theme: PrilaTheme.light(), routerConfig: r));
      r.push('/x');
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.ancestor(of: find.text('MAP'), matching: find.byType(SlideTransition)), findsNothing);
      expect(find.ancestor(of: find.text('MAP'), matching: find.byType(ScaleTransition)), findsNothing);
      expect(find.ancestor(of: find.text('MAP'), matching: find.byType(FadeTransition)), findsWidgets);
      expect(t.getTopLeft(find.text('MAP')).dy, 0); // stationary
      await t.pump(const Duration(milliseconds: 200));
    });

    testWidgets('modal picker route rises from below and settles in 240 ms', (t) async {
      final r = router((s) => AppTransitions.modalPage(state: s, child: const Scaffold(body: Text('PICK'))));
      await t.pumpWidget(MaterialApp.router(theme: PrilaTheme.light(), routerConfig: r));
      r.push('/x');
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      expect(t.getTopLeft(find.text('PICK')).dy, greaterThan(0));
      await t.pump(const Duration(milliseconds: 170));
      expect(t.getTopLeft(find.text('PICK')).dy, 0);
    });
  });

  group('sheets and dialogs', () {
    testWidgets('sheet style: 240 / 200 ms ease-out; no animation with reduce-motion', (t) async {
      late AnimationStyle normal;
      late AnimationStyle reduced;
      await t.pumpWidget(_app(home: Builder(builder: (c) {
        normal = AppTransitions.sheetStyle(c);
        return const SizedBox();
      })));
      await t.pumpWidget(_app(reduce: true, home: Builder(builder: (c) {
        reduced = AppTransitions.sheetStyle(c);
        return const SizedBox();
      })));
      expect(normal.duration, AppMotion.modalIn);
      expect(normal.reverseDuration, AppMotion.modalOut);
      expect(normal.curve, AppMotion.curve);
      expect(reduced.duration, Duration.zero);
    });

    testWidgets('showPrilaDialog: fade + 0.96 → 1 scale, flat themed dialog', (t) async {
      await t.pumpWidget(_app(home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showPrilaDialog<void>(context: context, builder: (_) => const AlertDialog(content: Text('SURE?'))),
          child: const Text('open'),
        ),
      )));
      await t.tap(find.text('open'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      final s = t.widget<ScaleTransition>(find.ancestor(of: find.byType(AlertDialog), matching: find.byType(ScaleTransition)).first);
      expect(s.scale.value, inExclusiveRange(0.96, 1.0));
      await t.pump(const Duration(milliseconds: 140));
      expect(t.widget<ScaleTransition>(find.ancestor(of: find.byType(AlertDialog), matching: find.byType(ScaleTransition)).first).scale.value, 1.0);
      final shape = Theme.of(t.element(find.byType(AlertDialog))).dialogTheme.shape as RoundedRectangleBorder;
      expect(shape.side.width, 1); // flat 1dp border kept
    });
  });

  group('home tabs', () {
    /// Combined opacity of every fade layer around the tabs (fade-through has an in and an out layer).
    double opacity(WidgetTester t) => t
        .widgetList<FadeTransition>(find.ancestor(of: find.byType(IndexedStack), matching: find.byType(FadeTransition)))
        .fold<double>(1, (o, f) => o * f.opacity.value);

    testWidgets('fade-through into the new tab (170 ms) and every tab keeps its state', (t) async {
      var index = 0;
      late StateSetter set;
      await t.pumpWidget(_app(home: StatefulBuilder(builder: (context, s) {
        set = s;
        return PrilaFadeThroughIndexedStack(index: index, children: const [_Counter('A'), _Counter('B')]);
      })));
      await t.tap(find.text('A:0'));
      await t.pump();
      expect(find.text('A:1'), findsOneWidget);

      set(() => index = 1);
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      expect(opacity(t), lessThan(1)); // fading through
      await t.pump(const Duration(milliseconds: 120));
      expect(opacity(t), 1);

      set(() => index = 0);
      await t.pumpAndSettle(); // finite: settles
      expect(find.text('A:1'), findsOneWidget); // state survived the round trip
    });

    testWidgets('reduce-motion: tab switch is instant', (t) async {
      var index = 0;
      late StateSetter set;
      await t.pumpWidget(_app(reduce: true, home: StatefulBuilder(builder: (context, s) {
        set = s;
        return PrilaFadeThroughIndexedStack(index: index, children: const [_Counter('A'), _Counter('B')]);
      })));
      set(() => index = 1);
      await t.pump();
      expect(opacity(t), 1);
    });
  });

  group('sign-in step switcher', () {
    testWidgets('phone → OTP slides forward, back slides the other way; 240 ms; instant with reduce-motion', (t) async {
      var otp = false;
      var reduce = false;
      late StateSetter set;
      Widget build() => _app(
            reduce: reduce,
            home: StatefulBuilder(builder: (context, s) {
              set = s;
              return SizedBox(
                width: 360,
                height: 400,
                child: PrilaSharedAxisSwitcher(
                  reverse: !otp,
                  fillColor: const Color(0x00000000),
                  child: KeyedSubtree(key: ValueKey(otp), child: Text(otp ? 'OTP' : 'PHONE')),
                ),
              );
            }),
          );
      await t.pumpWidget(build());
      set(() => otp = true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 120));
      expect(find.text('OTP'), findsOneWidget);
      expect(find.byType(PrilaSharedAxisSwitcher), findsOneWidget);
      await t.pump(const Duration(milliseconds: 130));
      await t.pump(); // the switcher drops the finished outgoing step on the next frame
      expect(find.text('PHONE'), findsNothing); // done within 240 ms

      set(() => otp = false);
      await t.pump();
      await t.pump(const Duration(milliseconds: 250));
      await t.pump();
      expect(find.text('PHONE'), findsOneWidget);
      expect(find.text('OTP'), findsNothing);

      reduce = true;
      await t.pumpWidget(build());
      set(() => otp = true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 1));
      await t.pump();
      expect(find.text('PHONE'), findsNothing); // instant
    });
  });
}
