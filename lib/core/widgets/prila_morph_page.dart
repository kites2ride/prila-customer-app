import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Page for the splash → login / home hand-off: the incoming screen fades up from a few dp below
/// (`Curves.easeOutCubic`) over the dark splash, so the launch never hard-cuts from black to white.
///
/// [quick] is the returning-rider path straight into Home: shorter and a little more lift.
/// With "remove animations" on the screen is simply shown.
CustomTransitionPage<void> prilaMorphPage({
  required GoRouterState state,
  required Widget child,
  bool quick = false,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: Duration(milliseconds: quick ? 320 : 500),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    transitionsBuilder: (context, animation, secondary, child) {
      if (MediaQuery.disableAnimationsOf(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: Offset(0, quick ? 0.04 : 0.02), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}
