import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Which way the label pill reaches out from the pin.
enum PillReach { right, left }

/// Pickup / drop marker: a hollow ring pin (coloured ring, white centre) on a short stem, optionally
/// with a white address pill + pencil above it.
///
/// Pin and pill are painted into ONE bitmap, so Google moves them together on the GPU: no
/// screen-coordinate overlay, no lag while the map is dragged or zoomed.
@immutable
class RingPinSpec {
  const RingPinSpec({
    required this.dpr,
    required this.ring,
    this.label,
    this.reach = PillReach.right,
    this.pillColor = Colors.white,
    this.textColor = Colors.black,
    this.mutedColor = Colors.grey,
  });

  final double dpr;
  final Color ring;

  /// null = pin only.
  final String? label;
  final PillReach reach;
  final Color pillColor;
  final Color textColor;
  final Color mutedColor;

  @override
  bool operator ==(Object other) =>
      other is RingPinSpec &&
      other.dpr == dpr &&
      other.ring == ring &&
      other.label == label &&
      other.reach == reach &&
      other.pillColor == pillColor &&
      other.textColor == textColor &&
      other.mutedColor == mutedColor;

  @override
  int get hashCode =>
      Object.hash(dpr, ring, label, reach, pillColor, textColor, mutedColor);
}

class RingPin {
  const RingPin(this.icon, this.anchor);
  final BitmapDescriptor icon;

  /// Marker anchor = the stem tip, as a fraction of the bitmap.
  final Offset anchor;
}

/// Max 14 characters, then "...".
String shortPinLabel(String s) {
  final t = s.trim();
  return t.length <= 14 ? t : '${t.substring(0, 14).trimRight()}...';
}

final ringPinProvider = FutureProvider.family<RingPin, RingPinSpec>(
  (ref, spec) => _paint(spec),
);

Future<RingPin> _paint(RingPinSpec spec) async {
  final dpr = math.max(1.0, spec.dpr);

  TextPainter? tp;
  final text = spec.label?.trim() ?? '';
  if (text.isNotEmpty) {
    tp = TextPainter(
      text: TextSpan(
        text: shortPinLabel(text),
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: spec.textColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
  }

  const padH = 12.0, pillH = 32.0, pencil = 13.0, gap = 7.0, tail = 6.0;
  const ringD = 24.0, stem = 9.0, margin = 6.0;
  // How far the pill sticks out on the side OPPOSITE to its reach (the pin sits this far in from the
  // pill's near end). Small, so the pill leans toward the route and stays on screen.
  const lean = 20.0;

  final pillW = tp == null ? 0.0 : padH + tp.width + gap + pencil + padH;
  final w = tp == null ? 34.0 : pillW + margin * 2;
  final tipX = tp == null
      ? w / 2
      : (spec.reach == PillReach.right ? margin + lean : margin + pillW - lean);
  final headTop = tp == null ? 3.0 : 2 + pillH + tail + 4;
  final ringCy = headTop + ringD / 2 + 1.5;
  final tipY = ringCy + ringD / 2 + stem;
  final h = tipY + 5;

  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(dpr);

  if (tp != null) {
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(margin, 2, pillW, pillH),
      const Radius.circular(12),
    );
    final tailPath = Path()
      ..moveTo(tipX - 6, 2 + pillH - 0.5)
      ..lineTo(tipX, 2 + pillH + tail)
      ..lineTo(tipX + 6, 2 + pillH - 0.5)
      ..close();
    final body = Path()
      ..addRRect(pill)
      ..addPath(tailPath, Offset.zero);
    c.drawPath(
      body.shift(const Offset(0, 1.5)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    c.drawPath(body, Paint()..color = spec.pillColor);
    tp.paint(c, Offset(margin + padH, 2 + (pillH - tp.height) / 2));
    _pencil(
      c,
      Offset(margin + padH + tp.width + gap, 2 + (pillH - pencil) / 2),
      pencil,
      spec.mutedColor,
    );
  }

  // Soft ground shadow, stem, then the hollow ring.
  c.drawOval(
    Rect.fromCenter(center: Offset(tipX, tipY), width: 10, height: 4),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
  );
  c.drawLine(
    Offset(tipX, ringCy + ringD / 2 - 1),
    Offset(tipX, tipY),
    Paint()
      ..color = spec.ring
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round,
  );
  c.drawCircle(
    Offset(tipX, ringCy),
    ringD / 2 + 1.5,
    Paint()..color = Colors.white,
  );
  c.drawCircle(Offset(tipX, ringCy), ringD / 2, Paint()..color = spec.ring);
  c.drawCircle(
    Offset(tipX, ringCy),
    ringD / 2 - 6.5,
    Paint()..color = Colors.white,
  );

  final img = await rec.endRecording().toImage(
    (w * dpr).ceil(),
    (h * dpr).ceil(),
  );
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  return RingPin(
    BitmapDescriptor.bytes(data!.buffer.asUint8List(), width: w, height: h),
    Offset(tipX / w, tipY / h),
  );
}

/// Tiny pencil (edit hint), drawn as a path so no icon font is needed inside a canvas.
void _pencil(Canvas c, Offset topLeft, double size, Color color) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final s = size;
  final p = Path()
    ..moveTo(s * 0.15, s * 0.85)
    ..lineTo(s * 0.2, s * 0.6)
    ..lineTo(s * 0.62, s * 0.18)
    ..lineTo(s * 0.82, s * 0.38)
    ..lineTo(s * 0.4, s * 0.8)
    ..close();
  c.save();
  c.translate(topLeft.dx, topLeft.dy);
  c.drawPath(p, paint);
  c.restore();
}
