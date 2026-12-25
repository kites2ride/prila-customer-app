import 'package:flutter/material.dart';

/// Shared frame for the phone ↔ OTP sign-in: a flat hero header, a flat curved divider and a
/// rounded-top sheet. Staying in one frame (instead of pushing a second route) lets the header
/// height, the step content and the sheet resize as one continuous motion. No gradients: the only
/// colours are the two flat surface colours the caller passes.
class AuthShell extends StatelessWidget {
  const AuthShell({
    super.key,
    required this.bannerColor,
    required this.sheetColor,
    required this.compact,
    required this.hero,
    required this.trailing,
    required this.leading,
    required this.stepKey,
    required this.step,
    required this.enter,
  });

  final Color bannerColor;
  final Color sheetColor;

  /// OTP step: the header shrinks to make room for the code boxes.
  final bool compact;

  /// Vehicle illustration (no logo on the customer sign-in).
  final Widget hero;

  /// Top-right header action (Help pill).
  final Widget trailing;

  /// Top-left header action (Back), only on the OTP step.
  final Widget? leading;

  /// Identity of the current step; a change cross-fades + slides to the new [step].
  final Object stepKey;
  final Widget step;

  /// 0 → 1 entrance: hero settles, sheet slides up. Owned by the page.
  final Animation<double> enter;

  static const stepDuration = Duration(milliseconds: 380);
  static const curveDepth = 16.0;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final dur = reduce ? Duration.zero : stepDuration;
    return LayoutBuilder(
      builder: (context, box) {
        final screenH = MediaQuery.sizeOf(context).height;
        // The Scaffold body shrinks when the keyboard opens: on a small phone reclaim header space
        // so the sheet always keeps its field and CTA in view.
        final short = box.maxHeight < 520;
        final full = short ? (box.maxHeight * 0.26).clamp(132.0, 170.0) : (screenH * 0.24).clamp(170.0, 260.0);
        final small = short ? 132.0 : (full * 0.62).clamp(124.0, 160.0);
        final headerH = compact ? small : full;
        return Column(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(end: headerH),
              duration: dur,
              curve: Curves.easeOutCubic,
              builder: (context, h, _) => SizedBox(
                height: h,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: SizedBox(
                          height: 48,
                          child: Stack(
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AnimatedSwitcher(duration: dur, child: leading ?? const SizedBox.shrink()),
                              ),
                              Align(alignment: Alignment.centerRight, child: trailing),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          // FittedBox: the hero scales down with the header instead of overflowing mid-animation.
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AnimatedBuilder(
                              animation: enter,
                              builder: (context, child) {
                                // Light vertical spring: icons drop in from 14 dp above and settle.
                                final t = const Interval(0.0, 0.7, curve: Curves.easeOutBack).transform(enter.value);
                                final fade = const Interval(0.0, 0.4, curve: Curves.easeOut).transform(enter.value);
                                return Opacity(
                                  opacity: fade,
                                  child: Transform.translate(offset: Offset(0, -14 * (1 - t)), child: child),
                                );
                              },
                              child: FittedBox(fit: BoxFit.scaleDown, child: hero),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: FadeTransition(
                opacity: CurvedAnimation(parent: enter, curve: const Interval(0.0, 0.5, curve: Curves.easeOut)),
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.14), end: Offset.zero)
                      .animate(CurvedAnimation(parent: enter, curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic))),
                  child: ClipPath(
                    clipper: const _CurvedTopClipper(curveDepth),
                    child: ColoredBox(
                      color: sheetColor,
                      child: SafeArea(
                        top: false,
                        child: AnimatedSwitcher(
                          duration: dur,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeIn,
                          layoutBuilder: (current, previous) => Stack(
                            fit: StackFit.expand,
                            children: [...previous, if (current != null) current],
                          ),
                          transitionBuilder: (child, animation) => FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(animation),
                              child: child,
                            ),
                          ),
                          child: KeyedSubtree(key: ValueKey(stepKey), child: step),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One step of the sheet: scrollable (small screen + keyboard never overflows) with the CTA pinned
/// to the bottom, and animates height changes of [children] (error line, resend
/// timer) with `AnimatedSize` + `Curves.easeOutCubic`.
class AuthStepLayout extends StatelessWidget {
  const AuthStepLayout({super.key, required this.children, this.footer, required this.cta});

  final List<Widget> children;
  final Widget? footer;
  final Widget cta;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, AuthShell.curveDepth + 20, 20, 8),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedSize(
                        duration: reduce ? Duration.zero : const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                      ),
                      const Spacer(),
                      if (footer != null) ...[const SizedBox(height: 16), footer!],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // CTA stays pinned (above the keyboard) while the content above scrolls on small screens.
        Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: cta),
      ],
    );
  }
}

/// Entrance stagger: fades + lifts [child] in at slot [index] of the page's `enter` animation
/// (≈60 ms apart on the 1000 ms entrance).
class Staggered extends StatelessWidget {
  const Staggered({super.key, required this.enter, required this.index, required this.child});

  final Animation<double> enter;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final begin = 0.22 + index * 0.06;
    final curved = CurvedAnimation(parent: enter, curve: Interval(begin, (begin + 0.38).clamp(0.0, 1.0), curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}

/// Sheet top edge: a shallow, flat arc (peak at the centre, [depth] lower at the sides).
class _CurvedTopClipper extends CustomClipper<Path> {
  const _CurvedTopClipper(this.depth);

  final double depth;

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, depth)
    ..quadraticBezierTo(size.width / 2, -depth, size.width, depth)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(_CurvedTopClipper old) => old.depth != depth;
}
