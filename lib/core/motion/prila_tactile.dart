import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// Tactile primitives for the "feel alive" polish. Flat only: no gradients, no blur, no shaders.
/// Every widget here honours reduce-motion (system "remove animations") through [PrilaMotion.reduced].

/// Press feedback: a 0.97 scale on touch-down (90 ms) that springs back on release.
///
/// It listens to raw pointers, so it never competes with the child's own tap handling (InkWell, button
/// taps) and adds no delay to it: the tap fires exactly as before, the scale is only visual.
class PrilaPressScale extends StatefulWidget {
  const PrilaPressScale({super.key, required this.child, this.enabled = true, this.scale = 0.97});
  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<PrilaPressScale> createState() => _PrilaPressScaleState();
}

class _PrilaPressScaleState extends State<PrilaPressScale> {
  var _down = false;

  void _set(bool v) {
    if (!widget.enabled || _down == v || !mounted) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (PrilaMotion.reduced(context)) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && widget.enabled ? widget.scale : 1,
        duration: const Duration(milliseconds: 90),
        curve: PrilaMotion.curve,
        child: widget.child,
      ),
    );
  }
}

/// A tappable surface with [PrilaPressScale] and a light `selectionClick` haptic.
/// Use for vehicle cards and quick-action tiles. Primary buttons use [PrilaPressScale] directly
/// (`PrilaButton` already has its own haptic).
class PrilaPressable extends StatelessWidget {
  const PrilaPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.haptic = true,
    this.borderRadius,
  });
  final Widget child;
  final VoidCallback? onTap;
  final bool haptic;

  /// Ripple shape; pass the child's own radius so the ink stays inside the card.
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return PrilaPressScale(
      enabled: onTap != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap == null
              ? null
              : () {
                  if (haptic) HapticFeedback.selectionClick();
                  onTap!();
                },
          child: child,
        ),
      ),
    );
  }
}

/// A crisp breathing dot for live things (pilot ETA, active ride). One solid dot plus one thin ring that
/// grows and fades; no glow, no gradient. Static under reduce-motion.
class PrilaPulseDot extends StatefulWidget {
  const PrilaPulseDot({super.key, this.color, this.size = 8});
  final Color? color;
  final double size;

  @override
  State<PrilaPulseDot> createState() => _PrilaPulseDotState();
}

class _PrilaPulseDotState extends State<PrilaPulseDot> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (PrilaMotion.reduced(context)) {
      _c?.dispose();
      _c = null;
    } else {
      _c ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.prilaColors.pickupGreen;
    final s = widget.size;
    final dot = Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: color));
    final c = _c;
    return ExcludeSemantics(
      child: SizedBox(
        width: s * 2.4,
        height: s * 2.4,
        child: c == null
            ? Center(child: dot)
            : RepaintBoundary(
                child: AnimatedBuilder(
                  animation: c,
                  builder: (context, _) {
                    final t = Curves.easeOut.transform(c.value);
                    final ring = s * (1 + 1.4 * t);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: ring,
                          height: ring,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: color.withValues(alpha: 0.55 * (1 - t)), width: 1.5),
                          ),
                        ),
                        dot,
                      ],
                    );
                  },
                ),
              ),
      ),
    );
  }
}

/// A money amount that rolls to its new value (260 ms) when the fare changes: switching Bike / Auto /
/// Parcel or applying a coupon. Tabular figures keep the digits from jittering. First paint is instant.
class PrilaAnimatedAmount extends StatelessWidget {
  const PrilaAnimatedAmount({super.key, required this.paise, required this.format, this.style, this.maxLines = 1});
  final int paise;
  final String Function(int paise) format;
  final TextStyle? style;
  final int maxLines;

  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final merged = (style ?? const TextStyle()).copyWith(fontFeatures: _tabular);
    if (PrilaMotion.reduced(context)) return Text(format(paise), style: merged, maxLines: maxLines);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: paise.toDouble(), end: paise.toDouble()),
      duration: PrilaMotion.slow - const Duration(milliseconds: 20),
      curve: PrilaMotion.curve,
      builder: (context, v, _) => Text(format(frameValue(v, paise)), style: merged, maxLines: maxLines),
    );
  }

  /// Value to show for an animation frame. Intermediate frames snap to whole rupees so the roll never
  /// flashes paise like "₹25.38"; the settled frame shows the exact server amount.
  static int frameValue(double v, int target) =>
      (v - target).abs() < 0.5 ? target : (v / 100).round() * 100;
}
