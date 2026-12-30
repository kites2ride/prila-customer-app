import 'package:animations/animations.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// One place for every screen-to-screen, sheet, dialog and tab transition (the pattern used by large Flutter
/// apps such as Cashew: one wrapper, no transition code scattered across widgets).
///
/// Spec: snappy and flat, Uber / Rapido style. Ease-out curves only (no bounce / elastic), no gradients, no blur.
/// Reduce-motion (system "remove animations") makes every transition here instant.
/// The Google Map is never slid or scaled: map screens use [fadePage] only, and in-page motion is for the
/// cards, pills and sheets floating above the map.
abstract final class AppMotion {
  /// Standard push (Settings, Rides, Wallet sub-pages, Support, Profile): forward / back.
  static const pushIn = Duration(milliseconds: 240);
  static const pushOut = Duration(milliseconds: 200);

  /// Bottom-up modal / picker routes and bottom sheets: open / close.
  static const modalIn = Duration(milliseconds: 240);
  static const modalOut = Duration(milliseconds: 200);

  /// Home shell tab switch (fade-through).
  static const tab = Duration(milliseconds: 170);

  /// Live ride status card swap, sign-in step swap.
  static const status = Duration(milliseconds: 200);
  static const authStep = Duration(milliseconds: 240);

  /// Dialogs: fade + scale 0.96 → 1.
  static const dialogIn = Duration(milliseconds: 180);
  static const dialogOut = Duration(milliseconds: 150);
  static const dialogScale = 0.96;

  /// Loading → loaded cross-fade.
  static const swap = Duration(milliseconds: 180);

  static const curve = Curves.easeOutCubic;
  static const reverseCurve = Curves.fastOutSlowIn;

  /// Horizontal travel of a pushed page (fraction of the width) and vertical travel of a modal page.
  static const pushSlide = 0.08;
  static const modalSlide = 0.06;

  /// Upward travel (dp) of an incoming live ride status card.
  static const statusRise = 8.0;

  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or zero when reduce-motion is on.
  static Duration of(BuildContext context, Duration d) => reduced(context) ? Duration.zero : d;
}

/// Subtle horizontal slide (8%) + fade for standard push routes: the incoming page slides in from the trailing
/// edge and the page underneath drifts a little the other way (no dimming, so nothing dark ever shows through).
Widget _pushTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (AppMotion.reduced(context)) return child;
  final rtl = Directionality.of(context) == TextDirection.rtl;
  final sign = rtl ? -1.0 : 1.0;
  final inCurve = CurvedAnimation(parent: animation, curve: AppMotion.curve, reverseCurve: AppMotion.reverseCurve);
  final outCurve = CurvedAnimation(parent: secondaryAnimation, curve: AppMotion.curve, reverseCurve: AppMotion.reverseCurve);
  return SlideTransition(
    position: Tween(begin: Offset.zero, end: Offset(-AppMotion.pushSlide * 0.4 * sign, 0)).animate(outCurve),
    child: SlideTransition(
      position: Tween(begin: Offset(AppMotion.pushSlide * sign, 0), end: Offset.zero).animate(inCurve),
      child: FadeTransition(opacity: inCurve, child: child),
    ),
  );
}

/// Bottom-up slide (6%) + fade for modal / picker routes (destination search).
Widget _modalTransition(BuildContext context, Animation<double> animation, Animation<double> _, Widget child) {
  if (AppMotion.reduced(context)) return child;
  final curved = CurvedAnimation(parent: animation, curve: AppMotion.curve, reverseCurve: AppMotion.reverseCurve);
  return SlideTransition(
    position: Tween(begin: const Offset(0, AppMotion.modalSlide), end: Offset.zero).animate(curved),
    child: FadeTransition(opacity: curved, child: child),
  );
}

/// Android: our subtle push for buttons and programmatic navigation. The predictive back gesture (enabled in the
/// manifest) still gets the system peek animation: while a back swipe is in progress the stock predictive-back
/// builder takes over for that frame.
class PrilaAndroidPageTransitionsBuilder extends PageTransitionsBuilder {
  const PrilaAndroidPageTransitionsBuilder();

  static const _predictive = PredictiveBackPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.pushIn;

  @override
  Duration get reverseTransitionDuration => AppMotion.pushOut;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // The stock builder hosts the back-gesture listener and runs the system peek during a swipe; for every other
    // push / pop it would fall back to Android's 25% fade-forwards, so we hand it a child that already carries our
    // transition and neutralise its fallback by giving it settled animations.
    return _predictive.buildTransitions(
      route,
      context,
      route.popGestureInProgress ? animation : kAlwaysCompleteAnimation,
      route.popGestureInProgress ? secondaryAnimation : kAlwaysDismissedAnimation,
      route.popGestureInProgress ? child : _pushTransition(context, animation, secondaryAnimation, child),
    );
  }
}

/// iOS / macOS: native swipe-back (Cupertino) kept, on our shorter timings.
class PrilaCupertinoPageTransitionsBuilder extends CupertinoPageTransitionsBuilder {
  const PrilaCupertinoPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 210);
}

abstract final class AppTransitions {
  /// Used by the app theme: every plain `GoRoute(builder: …)` / `MaterialPageRoute` gets the standard push.
  static const pageTransitionsTheme = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: PrilaAndroidPageTransitionsBuilder(),
      TargetPlatform.iOS: PrilaCupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: PrilaCupertinoPageTransitionsBuilder(),
    },
  );

  /// Bottom-up modal / picker route (no map on the page).
  static CustomTransitionPage<T> modalPage<T>({required GoRouterState state, required Widget child}) =>
      CustomTransitionPage<T>(
        key: state.pageKey,
        child: child,
        transitionDuration: AppMotion.modalIn,
        reverseTransitionDuration: AppMotion.modalOut,
        transitionsBuilder: _modalTransition,
      );

  /// Fade-only route for screens built around the Google Map (pin picker, confirm, live ride, trip details):
  /// the map is never slid or scaled, it simply fades in over the previous screen.
  static CustomTransitionPage<T> fadePage<T>({required GoRouterState state, required Widget child}) =>
      CustomTransitionPage<T>(
        key: state.pageKey,
        child: child,
        transitionDuration: AppMotion.pushIn,
        reverseTransitionDuration: AppMotion.pushOut,
        transitionsBuilder: (context, animation, _, child) => AppMotion.reduced(context)
            ? child
            : FadeTransition(
                opacity: CurvedAnimation(parent: animation, curve: AppMotion.curve, reverseCurve: AppMotion.reverseCurve),
                child: child,
              ),
      );

  /// Timing for `showModalBottomSheet(sheetAnimationStyle: …)`: 240 ms up, 200 ms down, ease-out; instant with
  /// reduce-motion. The barrier only fades (no black flash over the map).
  static AnimationStyle sheetStyle(BuildContext context) => AppMotion.reduced(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: AppMotion.modalIn,
          reverseDuration: AppMotion.modalOut,
          curve: AppMotion.curve,
          reverseCurve: AppMotion.reverseCurve,
        );

  /// Timing for `showDialog(animationStyle: …)` (the barrier / route fade).
  static AnimationStyle dialogStyle(BuildContext context) => AppMotion.reduced(context)
      ? AnimationStyle.noAnimation
      : AnimationStyle(
          duration: AppMotion.dialogIn,
          reverseDuration: AppMotion.dialogOut,
          curve: AppMotion.curve,
          reverseCurve: AppMotion.reverseCurve,
        );
}

/// `showDialog` with the shared dialog motion: route fade (180 ms) plus a subtle 0.96 → 1 scale on the dialog
/// itself. Same arguments and behaviour as `showDialog`; the dialog keeps the theme's flat 1dp border.
Future<T?> showPrilaDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  String? barrierLabel,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    useRootNavigator: useRootNavigator,
    animationStyle: AppTransitions.dialogStyle(context),
    builder: (ctx) => PrilaDialogScale(child: builder(ctx)),
  );
}

/// Scales its child 0.96 → 1 with the enclosing dialog route's animation (and back on close).
class PrilaDialogScale extends StatelessWidget {
  const PrilaDialogScale({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || AppMotion.reduced(context)) return child;
    return ScaleTransition(
      scale: Tween<double>(begin: AppMotion.dialogScale, end: 1).animate(
        CurvedAnimation(parent: animation, curve: AppMotion.curve, reverseCurve: AppMotion.reverseCurve),
      ),
      child: child,
    );
  }
}

/// Keeps every tab alive (IndexedStack) and plays a Material fade-through (170 ms) into the newly selected tab.
/// No map lives inside the tabs, so the slight fade-through scale is safe.
class PrilaFadeThroughIndexedStack extends StatefulWidget {
  const PrilaFadeThroughIndexedStack({super.key, required this.index, required this.children, this.fillColor});

  final int index;
  final List<Widget> children;
  final Color? fillColor;

  @override
  State<PrilaFadeThroughIndexedStack> createState() => _PrilaFadeThroughIndexedStackState();
}

class _PrilaFadeThroughIndexedStackState extends State<PrilaFadeThroughIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: AppMotion.tab, value: 1);

  @override
  void didUpdateWidget(PrilaFadeThroughIndexedStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      if (AppMotion.reduced(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeThroughTransition(
      animation: _c,
      secondaryAnimation: kAlwaysDismissedAnimation,
      fillColor: widget.fillColor ?? Colors.transparent,
      child: IndexedStack(index: widget.index, children: widget.children),
    );
  }
}

/// Swaps sign-in steps (phone ↔ OTP) inside the steady header: a horizontal shared-axis transition on the step
/// content only. [reverse] = going back (OTP → phone).
class PrilaSharedAxisSwitcher extends StatelessWidget {
  const PrilaSharedAxisSwitcher({super.key, required this.reverse, required this.fillColor, required this.child});

  final bool reverse;
  final Color fillColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Reduce-motion: plain swap. (Bypassing the switcher also covers turning the setting on mid-session; an
    // existing switcher would keep the old step's animation length.)
    if (AppMotion.reduced(context)) return child;
    return PageTransitionSwitcher(
      duration: AppMotion.authStep,
      reverse: reverse,
      layoutBuilder: (entries) => Stack(fit: StackFit.expand, children: entries),
      transitionBuilder: (child, primary, secondary) => SharedAxisTransition(
        animation: primary,
        secondaryAnimation: secondary,
        transitionType: SharedAxisTransitionType.horizontal,
        fillColor: fillColor,
        child: child,
      ),
      child: child,
    );
  }
}
