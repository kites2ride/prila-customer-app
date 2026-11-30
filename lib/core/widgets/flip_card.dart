import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Two-sided card that flips around its vertical axis (`rotateY` with a little perspective).
/// Only one face is ever painted or hit-tested; [flipped] picks which. With "reduce motion" on
/// (system setting) it swaps instantly instead of animating.
class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.flipped,
    this.duration = const Duration(milliseconds: 320),
  });

  final Widget front;
  final Widget back;
  final bool flipped;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return flipped ? back : front;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: flipped ? 1.0 : 0.0),
      duration: duration,
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) {
        final angle = t * math.pi; // 0..pi
        final showBack = angle > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: showBack
              // The back face is pre-rotated by pi so its content reads the right way round.
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(math.pi),
                  child: back,
                )
              : front,
        );
      },
    );
  }
}
