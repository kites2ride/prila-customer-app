import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// One place for UI motion timings so every screen feels the same: fast, flat, subtle.
///
/// Rules (see CLAUDE.md design system):
///  - 180-280 ms, a small slideY + fadeIn. No blur shaders, no gradients.
///  - Reduce-motion (system "remove animations") is honoured: widgets are returned untouched.
///  - NEVER wrap critical actions (SOS, Book, Cancel, Confirm) in these helpers, and never delay them.
///    Entrances are for content cards and rows only.
abstract final class PrilaMotion {
  static const fast = Duration(milliseconds: 180);
  static const normal = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 280);

  /// Gap between rows in a staggered entrance, and the cap so long lists never feel slow.
  static const stagger = Duration(milliseconds: 40);
  static const maxStaggerSteps = 6;

  /// Rows past this index appear instantly, so scrolling a long list never replays entrances.
  static const maxAnimatedRows = 8;

  static const curve = Curves.easeOutCubic;

  /// Fraction of the widget height the entrance travels (subtle, 6%).
  static const slideY = 0.06;

  /// Master switch. Widget tests turn it off (flutter_animate always starts a timer, which fails
  /// tests that finish before it fires); the animation tests turn it back on.
  static bool enabled = true;

  static bool reduced(BuildContext context) => !enabled || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
}

extension PrilaMotionX on Widget {
  /// Fast fade + slight rise. [index] staggers list rows (capped), [index] 0 has no delay.
  /// Returns the widget unchanged when reduce-motion is on.
  Widget prilaEnter(BuildContext context, {int index = 0}) {
    if (PrilaMotion.reduced(context) || index >= PrilaMotion.maxAnimatedRows) return this;
    final steps = index.clamp(0, PrilaMotion.maxStaggerSteps);
    return animate(delay: PrilaMotion.stagger * steps)
        .fadeIn(duration: PrilaMotion.normal, curve: PrilaMotion.curve)
        .slideY(begin: PrilaMotion.slideY, end: 0, duration: PrilaMotion.normal, curve: PrilaMotion.curve);
  }

  /// Subtle press/state feedback (small scale pop). Use on toggles and status cards, not on critical buttons.
  Widget prilaPop(BuildContext context, {required Object trigger}) {
    if (PrilaMotion.reduced(context)) return this;
    return animate(key: ValueKey(trigger)).scale(
      begin: const Offset(0.97, 0.97),
      end: const Offset(1, 1),
      duration: PrilaMotion.fast,
      curve: PrilaMotion.curve,
    );
  }
}
