import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/maps/geo.dart';

/// One GPS fix for a vehicle. [heading] 0 / null means "unknown": the bearing is derived from the
/// movement instead.
@immutable
class VehicleFix {
  const VehicleFix({
    required this.id,
    required this.position,
    required this.vehicleType,
    this.heading,
    this.at,
  });
  final String id;
  final LatLng position;
  final String vehicleType;
  final double? heading;

  /// When the server recorded this fix. A fix that is not newer than the one already applied is
  /// ignored (out-of-order response), so the marker never jumps back. null = no ordering known.
  final DateTime? at;
}

/// A vehicle as drawn right now (mid-glide).
@immutable
class ShownVehicle {
  const ShownVehicle({
    required this.id,
    required this.position,
    required this.heading,
    required this.vehicleType,
  });
  final String id;
  final LatLng position;
  final double heading;
  final String vehicleType;
}

class _Track {
  _Track(this.fix, double heading)
    : from = fix.position,
      to = fix.position,
      headingFrom = heading,
      headingTo = heading,
      shownPos = fix.position,
      shownHeading = heading;

  VehicleFix fix;
  LatLng from;
  LatLng to;
  double headingFrom;
  double headingTo;
  LatLng shownPos;
  double shownHeading;
  DateTime? at;
}

/// Glides vehicle markers between GPS fixes and turns them the short way round.
///
/// Feed it the full set of visible vehicles with [update]; call [clear] to drop them. It owns one
/// [AnimationController] (disposed in [dispose]) and calls [onChanged] while gliding (~25 fps, so
/// platform-channel traffic stays low) — the host rebuilds its markers from [markers].
class AnimatedVehicleMarkerController {
  AnimatedVehicleMarkerController({
    required TickerProvider vsync,
    this.onChanged,
    this.onSettled,
    this.duration = const Duration(milliseconds: 1500),
  }) {
    _anim = AnimationController(vsync: vsync, duration: duration)
      ..addListener(_tick);
  }

  /// Optional full-rebuild hook. Prefer listening to [revision] with a ListenableBuilder around the map
  /// only, so a glide never rebuilds the whole screen.
  final VoidCallback? onChanged;

  /// Bumped on every visible change (glide frame, add / remove, snap).
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  void _notify() {
    revision.value++;
    onChanged?.call();
  }

  /// Called once a glide has finished (the vehicles are at their targets).
  final VoidCallback? onSettled;
  final Duration duration;

  late final AnimationController _anim;
  final _tracks = <String, _Track>{};
  double _lastValue = 0;
  var _disposed = false;

  /// Set by [snap]: the next accepted fix is applied at once instead of gliding (app just resumed).
  var _snapNext = false;

  /// Movement under this (metres) is GPS jitter: it must not spin the icon.
  static const _minTurnM = 3.0;

  bool get isEmpty => _tracks.isEmpty;
  bool get settled => !_anim.isAnimating;

  /// Where vehicle [id] is drawn right now.
  LatLng? positionOf(String id) => _tracks[id]?.shownPos;

  Iterable<ShownVehicle> get vehicles => _tracks.values.map(
    (t) => ShownVehicle(
      id: t.fix.id,
      position: t.shownPos,
      heading: t.shownHeading,
      vehicleType: t.fix.vehicleType,
    ),
  );

  /// Shortest signed turn from [from] to [to] in degrees, in (-180, 180].
  /// 355° → 5° is +10°, not -350°.
  static double shortestDelta(double from, double to) =>
      ((to - from + 540) % 360) - 180;

  /// Replaces the visible set. New vehicles appear in place (no glide from nowhere); existing ones
  /// glide from where they are drawn now; vehicles missing from [fixes] are removed.
  void update(Iterable<VehicleFix> fixes) {
    if (_disposed) return;
    final seen = <String>{};
    var moving = false;
    var snapped = false;
    for (final f in fixes) {
      seen.add(f.id);
      final t = _tracks[f.id];
      final given = _validHeading(f.heading);
      if (t == null) {
        _tracks[f.id] = _Track(f, given ?? 0)..at = f.at;
        continue;
      }
      final last = t.at;
      if (f.at != null && last != null && !f.at!.isAfter(last)) {
        continue; // same or older than what is drawn: ignore (the vehicle stays in the visible set)
      }
      t.at = f.at ?? last;
      t.fix = f;
      t.from = t.shownPos;
      t.headingFrom = t.shownHeading;
      t.to = f.position;
      final snapNow = _snapNext;
      if (given != null) {
        t.headingTo = given;
      } else if (Geo.distanceM(t.from, t.to) > _minTurnM) {
        t.headingTo = Geo.bearing(t.from, t.to); // no heading from the server
      } else {
        t.headingTo =
            t.headingFrom; // not really moving: keep facing the same way
      }
      if (snapNow) {
        t.shownPos = t.to;
        t.shownHeading = t.headingTo;
        t.from = t.to;
        t.headingFrom = t.headingTo;
        snapped = true;
      } else if (Geo.distanceM(t.from, t.to) > 0.5 ||
          shortestDelta(t.headingFrom, t.headingTo).abs() > 0.5) {
        moving = true;
      }
    }
    if (snapped) {
      _snapNext = false;
      _anim.stop();
    }
    final removed = _tracks.keys.where((k) => !seen.contains(k)).toList();
    _tracks.removeWhere((k, _) => !seen.contains(k));
    if (moving) {
      _anim.forward(from: 0);
    }
    if (moving || snapped || removed.isNotEmpty || _anim.isDismissed) _notify();
  }

  /// App back from the background: finish any glide at once (draw every vehicle at its latest target)
  /// and let the next newer fix appear in place instead of gliding across the distance travelled.
  void snap() {
    if (_disposed) return;
    _anim.stop();
    for (final k in _tracks.values) {
      k.shownPos = k.to;
      k.shownHeading = k.headingTo;
      k.from = k.to;
      k.headingFrom = k.headingTo;
    }
    _snapNext = true;
    _notify();
  }

  /// Removes every vehicle at once (service switched, pilot assigned…).
  void clear() {
    if (_disposed || _tracks.isEmpty) return;
    _anim.stop();
    _tracks.clear();
    _snapNext = false;
    _notify();
  }

  /// null / 0 → unknown. (A real due-north heading of exactly 0 is indistinguishable from "missing"
  /// and is handled by the bearing fallback, which gives the same answer while moving north.)
  static double? _validHeading(double? h) {
    if (h == null || !h.isFinite || h == 0) return null;
    return ((h % 360) + 360) % 360;
  }

  void _tick() {
    final done = _anim.value >= 1;
    // ~25 fps, measured on the animation's own clock (not wall time).
    final sinceMs = (_anim.value - _lastValue).abs() * duration.inMilliseconds;
    if (!done && _anim.value > 0 && sinceMs < 40) return;
    _lastValue = _anim.value;
    final t = Curves.linear.transform(_anim.value);
    for (final k in _tracks.values) {
      k.shownPos = Geo.lerp(k.from, k.to, t);
      k.shownHeading =
          (k.headingFrom +
              shortestDelta(k.headingFrom, k.headingTo) * t +
              360) %
          360;
    }
    _notify();
    if (done) onSettled?.call();
  }

  /// Flat, centre-anchored, rotated markers — one per vehicle. [iconFor] returns null until the
  /// icon exists (the marker is then skipped, never drawn with a wrong icon).
  Set<Marker> markers({
    required BitmapDescriptor? Function(String vehicleType) iconFor,
    VoidCallback? Function(ShownVehicle v)? onTap,
    String idPrefix = 'veh_',
    int zIndex = 3,
  }) {
    final out = <Marker>{};
    for (final v in vehicles) {
      final icon = iconFor(v.vehicleType);
      if (icon == null) continue;
      out.add(
        Marker(
          markerId: MarkerId('$idPrefix${v.id}'),
          position: v.position,
          icon: icon,
          rotation: v.heading,
          flat: true,
          anchor: const Offset(0.5, 0.5),
          consumeTapEvents: true,
          zIndexInt: zIndex,
          onTap: onTap?.call(v),
        ),
      );
    }
    return out;
  }

  void dispose() {
    _disposed = true;
    _anim.dispose();
    revision.dispose();
    _tracks.clear();
  }
}
