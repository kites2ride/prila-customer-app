import 'package:flutter/material.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/service_icon.dart';

/// "Finding a pilot": expanding rings around a solid centre badge. Flat — no gradient, no glow.
class RadarSearchAnimation extends StatefulWidget {
  const RadarSearchAnimation({super.key, this.size = 180});
  final double size;

  @override
  State<RadarSearchAnimation> createState() => _RadarSearchAnimationState();
}

class _RadarSearchAnimationState extends State<RadarSearchAnimation> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          return CustomPaint(
            painter: _RadarPainter(progress: _c.value, color: c.brandAccent),
            child: Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.brandDark),
                child: Icon(serviceIcon('bike'), color: c.textOnDark, size: 24),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1.0;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: (1 - t) * 0.55);
      canvas.drawCircle(center, maxR * t, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => oldDelegate.progress != progress;
}
