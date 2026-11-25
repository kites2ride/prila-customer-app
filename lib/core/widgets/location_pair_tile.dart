import 'package:flutter/material.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/service_icon.dart';

/// Pickup → drop: solid green circle, dashed connector, solid red square (never map pins).
class LocationPairTile extends StatelessWidget {
  const LocationPairTile({
    super.key,
    required this.pickup,
    required this.drop,
    this.pickupLabel = 'Pickup',
    this.dropLabel = 'Drop',
  });

  final String pickup;
  final String drop;
  final String pickupLabel;
  final String dropLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final label = text.labelSmall?.copyWith(fontSize: 11);
    final address = text.titleSmall?.copyWith(fontSize: 14);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            children: [
              TripDot(color: c.pickupGreen),
              const DashedConnector(height: 30),
              TripDot(color: c.dropRed, square: true),
            ],
          ),
        ),
        const SizedBox(width: PrilaSpace.md + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pickupLabel, style: label),
              Text(pickup, maxLines: 2, overflow: TextOverflow.ellipsis, style: address),
              const SizedBox(height: 10),
              Text(dropLabel, style: label),
              Text(drop, maxLines: 2, overflow: TextOverflow.ellipsis, style: address),
            ],
          ),
        ),
      ],
    );
  }
}

/// 1.5px dashed vertical connector between pickup and drop dots.
class DashedConnector extends StatelessWidget {
  const DashedConnector({super.key, required this.height});
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return SizedBox(
      height: height,
      width: 10,
      child: Center(
        child: CustomPaint(size: Size(1.5, height), painter: _DashPainter(c.borderStrong)),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    var y = 3.0;
    while (y < size.height - 3) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + 4), p);
      y += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) => old.color != color;
}
