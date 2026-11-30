import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Vehicle types we can draw. Anything else falls back to [bike].
const kVehicleTypes = ['bike', 'auto', 'parcel', 'logistics'];

String normalizeVehicleType(Object? raw) {
  final t = raw is String ? raw.toLowerCase() : '';
  return kVehicleTypes.contains(t) ? t : 'bike';
}

/// Top-down (bird's-eye) vehicle icons drawn in code, facing North (0°); the map rotates them by
/// heading. Generated once per device pixel ratio and cached, so switching services never
/// flickers or redraws.
abstract final class VehicleMarkerFactory {
  /// Logical size (dp) of every icon, incl. a little room for the ground shadow.
  static const size = 36.0;

  /// Hook for swapping in designer PNGs later: `assetOverrides['bike'] = 'assets/vehicles/bike.png'`.
  /// An override wins over the drawn icon for that type.
  static final Map<String, String> assetOverrides = {};

  static final Map<String, BitmapDescriptor> _cache = {};
  static final Map<String, Future<BitmapDescriptor>> _inFlight = {};

  static String _key(String type, double dpr) => '$type@${dpr.toStringAsFixed(2)}';

  /// Cached icon, or null while it has not been generated yet.
  static BitmapDescriptor? cached(String type, double dpr) =>
      _cache[_key(normalizeVehicleType(type), dpr)];

  /// Draws every type once. Await it before showing markers to avoid any first-use flicker.
  static Future<void> preload(double dpr) async {
    await Future.wait(kVehicleTypes.map((t) => load(t, dpr)));
  }

  static Future<BitmapDescriptor> load(String type, double dpr) {
    final t = normalizeVehicleType(type);
    final key = _key(t, dpr);
    final hit = _cache[key];
    if (hit != null) return Future.value(hit);
    return _inFlight[key] ??= _create(t, dpr).then((d) {
      _cache[key] = d;
      _inFlight.remove(key);
      return d;
    }, onError: (Object e, StackTrace s) {
      _inFlight.remove(key); // allow a retry
      Error.throwWithStackTrace(e, s);
    });
  }

  @visibleForTesting
  static void clearCache() {
    _cache.clear();
    _inFlight.clear();
  }

  static Future<BitmapDescriptor> _create(String type, double dpr) async {
    final asset = assetOverrides[type];
    if (asset != null) {
      return BitmapDescriptor.asset(
        ImageConfiguration(devicePixelRatio: dpr),
        asset,
        width: size,
        height: size,
      );
    }
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)..scale(dpr);
    switch (type) {
      case 'auto':
        _auto(c);
      case 'parcel':
        _scooter(c, box: true);
      case 'logistics':
        _truck(c);
      default:
        _scooter(c);
    }
    final img = await rec.endRecording().toImage(
      (size * dpr).ceil(),
      (size * dpr).ceil(),
    );
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return BitmapDescriptor.bytes(
      data!.buffer.asUint8List(),
      width: size,
      height: size,
    );
  }

  // ---- palette -------------------------------------------------------------------------------
  static const _obsidian = Color(0xFF0B1220);
  static const _blue = Color(0xFF2563EB);
  static const _tyre = Color(0xFF1F2937);
  static const _glass = Color(0xFF9CC4F5);
  static const _autoGreen = Color(0xFF1B8A4B);
  static const _autoYellow = Color(0xFFFFC107);
  static const _amber = Color(0xFFF59E0B);
  static const _amberDark = Color(0xFFB45309);
  static const _emerald = Color(0xFF059669);
  static const _white = Color(0xFFF8FAFC);

  static Paint _fill(Color c) => Paint()..color = c;

  /// Soft ground shadow: the same shape, nudged down-right and blurred.
  static void _shadow(Canvas c, RRect r) {
    c.drawRRect(
      r.shift(const Offset(1.4, 2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
    );
  }

  static RRect _rr(double l, double t, double w, double h, double r) =>
      RRect.fromRectAndRadius(Rect.fromLTWH(l, t, w, h), Radius.circular(r));

  /// Scooter / motorcycle seen from above: front wheel up, handlebars, body, seat, rear wheel.
  static void _scooter(Canvas c, {bool box = false}) {
    const cx = size / 2;
    _shadow(c, _rr(cx - 4.5, 3, 9, 30, 4));
    c.drawRRect(_rr(cx - 2, 3, 4, 8, 2), _fill(_tyre)); // front wheel
    c.drawRRect(_rr(cx - 2.3, 25, 4.6, 8, 2.2), _fill(_tyre)); // rear wheel
    c.drawRRect(_rr(cx - 4, 8, 8, 21, 4), _fill(_obsidian)); // body
    c.drawRRect(_rr(cx - 3, 16, 6, 9, 3), _fill(_blue)); // seat
    c.drawRRect(_rr(cx - 2.2, 9.5, 4.4, 5, 2), _fill(_blue)); // front fairing
    c.drawLine(
      const Offset(cx - 9, 11.5),
      const Offset(cx + 9, 11.5),
      Paint()
        ..color = _obsidian
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    ); // handlebars
    c.drawCircle(const Offset(cx - 9, 11.5), 1.3, _fill(_white));
    c.drawCircle(const Offset(cx + 9, 11.5), 1.3, _fill(_white));
    if (box) {
      final rack = _rr(cx - 6, 19, 12, 12.5, 2.2);
      c.drawRRect(rack, _fill(_amber));
      c.drawRRect(
        rack,
        Paint()
          ..color = _amberDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      c.drawLine(
        const Offset(cx, 19.6),
        const Offset(cx, 30.9),
        Paint()
          ..color = _amberDark
          ..strokeWidth = 1,
      ); // tape line
    }
  }

  /// Auto-rickshaw roof: yellow hood + single front wheel, green canopy, windscreen, rear wheels.
  static void _auto(Canvas c) {
    const cx = size / 2;
    _shadow(c, _rr(cx - 8, 4, 16, 28, 5));
    c.drawRRect(_rr(cx - 1.8, 2.5, 3.6, 6, 1.6), _fill(_tyre)); // front wheel
    c.drawRRect(_rr(cx - 11, 22, 3.6, 8, 1.6), _fill(_tyre)); // rear wheels
    c.drawRRect(_rr(cx + 7.4, 22, 3.6, 8, 1.6), _fill(_tyre));
    c.drawRRect(_rr(cx - 4.5, 5, 9, 9, 3.5), _fill(_autoYellow)); // hood
    c.drawRRect(_rr(cx - 8, 11, 16, 20, 4.5), _fill(_autoGreen)); // canopy
    c.drawRRect(_rr(cx - 6.2, 11.8, 12.4, 3.4, 1.6), _fill(_glass)); // windscreen
    c.drawRRect(_rr(cx - 6, 17.5, 12, 11, 3), _fill(_autoYellow)); // roof panel
    c.drawRRect(
      _rr(cx - 8, 11, 16, 20, 4.5),
      Paint()
        ..color = _obsidian.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  /// Compact mini-truck: emerald cab with windscreen, white cargo bed with an emerald stripe.
  static void _truck(Canvas c) {
    const cx = size / 2;
    _shadow(c, _rr(cx - 7.5, 3, 15, 31, 3));
    for (final y in [6.0, 24.0]) {
      c.drawRRect(_rr(cx - 9.6, y, 3, 7, 1.4), _fill(_tyre)); // wheels
      c.drawRRect(_rr(cx + 6.6, y, 3, 7, 1.4), _fill(_tyre));
    }
    c.drawRRect(_rr(cx - 7, 13, 14, 20, 2), _fill(_white)); // cargo bed
    c.drawRRect(
      _rr(cx - 7, 13, 14, 20, 2),
      Paint()
        ..color = _tyre.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    c.drawRect(Rect.fromLTWH(cx - 1.4, 14.5, 2.8, 17), _fill(_emerald)); // stripe
    c.drawRRect(_rr(cx - 7, 3.5, 14, 10.5, 3), _fill(_emerald)); // cab
    c.drawRRect(_rr(cx - 5.4, 5, 10.8, 3.4, 1.4), _fill(_glass)); // windscreen
    c.drawRRect(_rr(cx - 5.4, 10, 10.8, 2.6, 1), _fill(_obsidian.withValues(alpha: 0.25)));
  }
}
