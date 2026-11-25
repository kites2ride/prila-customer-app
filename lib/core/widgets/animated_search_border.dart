import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Plays a one-shot traveling sheen around [child]'s rounded border when first built,
/// then rests (the child keeps its own normal 1px border).
class AnimatedSearchBorder extends StatefulWidget {
  const AnimatedSearchBorder({super.key, required this.child, this.borderRadius = 16});

  final Widget child;
  final double borderRadius;

  @override
  State<AnimatedSearchBorder> createState() => _AnimatedSearchBorderState();
}

class _AnimatedSearchBorderState extends State<AnimatedSearchBorder> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      foregroundPainter: _SweepPainter(
        animation: _controller,
        radius: widget.borderRadius,
        // Light: cool slate/silver sheen; dark: crisp white glow.
        colors: dark ? const [Color(0xFFFFFFFF), Color(0xFFFFFFFF)] : const [Color(0xFF0F172A), Color(0xFF64748B)],
      ),
      child: widget.child,
    );
  }
}

class _SweepPainter extends CustomPainter {
  _SweepPainter({required this.animation, required this.radius, required this.colors}) : super(repaint: animation);

  final Animation<double> animation;
  final double radius;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t <= 0 || t >= 1) return;
    // Fade in 0 → 0.15, hold to 0.80, fade out to 1.0.
    final opacity = t < 0.15 ? t / 0.15 : (t <= 0.80 ? 1.0 : (1 - t) / 0.20);

    const stroke = 2.0;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(stroke / 2 - 0.5), Radius.circular(radius));
    final head = colors.last.withValues(alpha: opacity);
    final tail = colors.first.withValues(alpha: opacity * 0.55);
    const clear = Color(0x00000000);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..shader = SweepGradient(
        transform: GradientRotation(t * 2 * math.pi),
        colors: [clear, clear, tail, head, clear],
        stops: const [0.0, 0.62, 0.8, 0.95, 0.96],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.radius != radius || old.colors != colors;
}
