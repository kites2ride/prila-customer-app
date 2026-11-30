import 'package:flutter/material.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// Quick flat success mark: a solid green disc pops in, then a white tick draws itself.
/// About 600 ms, plays once. With "reduce motion" on it just shows the finished tick.
class SuccessCheck extends StatelessWidget {
  const SuccessCheck({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.linear,
        builder: (context, t, _) {
          final pop = Curves.easeOutBack.transform((t / 0.45).clamp(0.0, 1.0));
          final draw = Curves.easeOut.transform(
            ((t - 0.35) / 0.65).clamp(0.0, 1.0),
          );
          return Transform.scale(
            scale: pop,
            child: CustomPaint(
              size: Size.square(size),
              painter: _CheckPainter(
                disc: c.pickupGreen,
                tick: c.textOnDark,
                progress: draw,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.disc,
    required this.tick,
    required this.progress,
  });
  final Color disc;
  final Color tick;
  final double progress;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawCircle(
      s.center(Offset.zero),
      s.width / 2,
      Paint()..color = disc,
    );
    final path = Path()
      ..moveTo(s.width * 0.28, s.height * 0.52)
      ..lineTo(s.width * 0.44, s.height * 0.67)
      ..lineTo(s.width * 0.73, s.height * 0.36);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = tick
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * 0.085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.disc != disc || old.tick != tick;
}
