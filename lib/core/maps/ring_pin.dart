import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Route pin: a lollipop (20dp coloured head with a white dot, thin vertical stem, tiny ground
/// shadow). Pins carry no text: the addresses live in the search screen, never on the map.
///
/// Painted into one bitmap, so Google moves it on the GPU with no lag while the map is dragged.
@immutable
class RingPinSpec {
  const RingPinSpec({
    required this.dpr,
    required this.isPickup,
    required this.isDark,
  });

  final double dpr;
  final bool isPickup;
  final bool isDark;

  @override
  bool operator ==(Object other) =>
      other is RingPinSpec &&
      other.dpr == dpr &&
      other.isPickup == isPickup &&
      other.isDark == isDark;

  @override
  int get hashCode => Object.hash(dpr, isPickup, isDark);
}

class RingPin {
  const RingPin(this.icon, this.anchor);
  final BitmapDescriptor icon;

  /// Marker anchor = the stem tip, as a fraction of the bitmap.
  final Offset anchor;
}

final ringPinProvider = FutureProvider.family<RingPin, RingPinSpec>(
  (ref, spec) => buildRoutePinMarker(
    isPickup: spec.isPickup,
    devicePixelRatio: spec.dpr,
    isDark: spec.isDark,
  ),
);

const _green = Color(0xFF16A34A);
const _red = Color(0xFFDC2626);

/// Paints the pin and returns the descriptor with the anchor on the stem tip.
Future<RingPin> buildRoutePinMarker({
  required bool isPickup,
  required double devicePixelRatio,
  required bool isDark,
}) async {
  final dpr = math.max(1.0, devicePixelRatio);

  // Geometry (dp).
  const headD = 20.0, dotD = 7.5, stemW = 2.0, stemH = 11.0;
  const w = 34.0, headTop = 3.0;
  const cx = w / 2;
  const headCy = headTop + headD / 2;
  const stemTop = headTop + headD;
  const tipY = stemTop + stemH;
  const h = tipY + 2; // room for the half-height of the ground shadow

  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(dpr);

  // Tiny ground shadow centred on the stem tip.
  c.drawOval(
    Rect.fromCenter(center: const Offset(cx, tipY), width: 8, height: 3),
    Paint()..color = Colors.black.withValues(alpha: 0.25),
  );
  // Thin vertical stem straight down from the bottom centre of the head.
  c.drawLine(
    const Offset(cx, stemTop - 0.5),
    const Offset(cx, tipY),
    Paint()
      ..color = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B)
      ..strokeWidth = stemW
      ..strokeCap = StrokeCap.butt,
  );
  // Lollipop head: solid colour with a white centre dot (reads as a thick ring).
  c.drawCircle(
    const Offset(cx, headCy),
    headD / 2,
    Paint()..color = isPickup ? _green : _red,
  );
  c.drawCircle(
    const Offset(cx, headCy),
    dotD / 2,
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
    const Offset(cx / w, tipY / h),
  );
}
