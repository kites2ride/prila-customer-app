/// Pure helpers for the Activity list and Trip details screens (no Flutter, easy to test).
library;

import 'package:customer/features/places/domain/place.dart' show stripPlusCode;

bool isCompletedStatus(String s) => s == 'completed' || s == 'paid';
bool isCancelledStatus(String s) =>
    s.startsWith('cancelled') || s == 'no_pilot_found';

/// 4425 → "₹44.25". Null / negative → "₹0.00" (never a made-up number).
String inr2(num? paise) {
  final p = (paise ?? 0) < 0 ? 0 : (paise ?? 0);
  return '₹${(p / 100).toStringAsFixed(2)}';
}

/// Headline money: whole rupees when there are no paise ("₹25"), else two decimals ("₹25.50").
/// Null / negative → "₹0". Display only; the amount itself always comes from the server.
String inrExact(num? paise) => '₹${rupeesExact(paise)}';

/// [inrExact] without the symbol, for strings that already carry "₹" ("50" or "50.50").
/// The server charges whole paise, so the UI must show the same amount, never a rounded rupee.
String rupeesExact(num? paise) {
  final p = ((paise ?? 0) < 0 ? 0 : (paise ?? 0)).round();
  return p % 100 == 0 ? '${p ~/ 100}' : (p / 100).toStringAsFixed(2);
}

/// What the rider paid: ₹0.00 for a cancelled ride, else the stored total.
int paidPaise(Map<String, dynamic> trip) {
  if (isCancelledStatus(trip['status']?.toString() ?? '')) return 0;
  final v = trip['fareTotalPaise'];
  return v is num ? v.toInt() : 0;
}

/// First time the ride entered [status] in its timeline (`[{at, to}]`), or null.
DateTime? timelineAt(Object? timeline, String status) {
  if (timeline is! List) return null;
  for (final e in timeline) {
    if (e is Map && e['to'] == status) {
      final at = e['at'];
      final d = at is String ? DateTime.tryParse(at) : null;
      if (d != null) return d.toLocal();
    }
  }
  return null;
}

DateTime? tripCreatedAt(Map<String, dynamic> trip) {
  final v = trip['createdAt'];
  return v is String ? DateTime.tryParse(v)?.toLocal() : null;
}

DateTime? _field(Map<String, dynamic> trip, List<String> keys) {
  for (final k in keys) {
    final v = trip[k];
    final d = v is String ? DateTime.tryParse(v)?.toLocal() : null;
    if (d != null) return d;
  }
  return null;
}

/// Pickup = when the trip started (`startedAt` / `pickedUpAt`, else the timeline's `in_progress`).
DateTime? tripPickupAt(Map<String, dynamic> trip) =>
    _field(trip, const ['startedAt', 'pickedUpAt']) ??
    timelineAt(trip['timeline'], 'in_progress');

/// Drop = when it completed (`completedAt`, else the timeline's `completed` / `paid`).
DateTime? tripDropAt(Map<String, dynamic> trip) =>
    _field(trip, const ['completedAt']) ??
    timelineAt(trip['timeline'], 'completed') ??
    timelineAt(trip['timeline'], 'paid');

/// Short place label: the first segment of the address ("Nayeem Nagar, Hanamkonda" → "Nayeem Nagar"),
/// else the stored name. Empty when the trip has neither.
String shortPlace(Object? place) {
  if (place is! Map) return '';
  final a = stripPlusCode(place['address']?.toString() ?? '');
  if (a.isNotEmpty) return a.split(',').first.trim();
  return stripPlusCode(place['name']?.toString() ?? '');
}

/// Full address for the timeline, falling back to the name.
String fullPlace(Object? place) {
  if (place is! Map) return '';
  final a = stripPlusCode(place['address']?.toString() ?? '');
  return a.isNotEmpty ? a : stripPlusCode(place['name']?.toString() ?? '');
}

/// The driver's display name when the server sends a pilot card; null otherwise.
String? tripDriverName(Map<String, dynamic> trip) {
  final n = trip['pilot'] is Map
      ? (trip['pilot'] as Map)['name']
      : trip['pilotName'];
  return n is String && n.trim().isNotEmpty ? n.trim() : null;
}

/// 1–5 when the rider has rated, else null.
int? tripRating(Map<String, dynamic> trip) {
  final v = trip['riderRating'];
  return v is num && v >= 1 && v <= 5 ? v.round() : null;
}

enum FareLineKind {
  base,
  distance,
  time,
  waiting,
  boost,
  discount,
  platform,
  cancelDues,
}

class FareLine {
  const FareLine(this.kind, this.paise);
  final FareLineKind kind;

  /// Positive amount; [FareLineKind.discount] is shown as a deduction.
  final int paise;
}

/// Receipt lines from the stored fare. Only lines the server actually priced (> 0) are returned.
List<FareLine> fareLines(Object? fare) {
  if (fare is! Map) return const [];
  int v(String k) {
    final x = fare[k];
    return x is num && x > 0 ? x.toInt() : 0;
  }

  return [
    for (final (kind, key) in const [
      (FareLineKind.base, 'baseFarePaise'),
      (FareLineKind.distance, 'distancePaise'),
      (FareLineKind.time, 'timePaise'),
      (FareLineKind.waiting, 'waitingPaise'),
      (FareLineKind.boost, 'boostPaise'),
      (FareLineKind.discount, 'discountPaise'),
      (FareLineKind.platform, 'platformFeePaise'),
      (FareLineKind.cancelDues, 'cancelDuesPaise'),
    ])
      if (v(key) > 0) FareLine(kind, v(key)),
  ];
}

/// Where the pilot-arrived wait stands. Derived purely from server timestamps so it survives rebuilds.
class WaitStatus {
  const WaitStatus({
    required this.elapsedSeconds,
    required this.freeSeconds,
    required this.ratePaisePerMin,
  });
  final int elapsedSeconds;
  final int freeSeconds;
  final int ratePaisePerMin;

  bool get charging => elapsedSeconds >= freeSeconds;

  /// Seconds left of the free wait, or seconds spent past it once charging.
  int get displaySeconds =>
      charging ? elapsedSeconds - freeSeconds : freeSeconds - elapsedSeconds;
}

/// Null when the ride has no arrival time (never guess).
WaitStatus? waitStatus(Map<String, dynamic>? ride, DateTime now) {
  if (ride == null) return null;
  final raw = ride['arrivedAt'];
  final arrived =
      (raw is String ? DateTime.tryParse(raw)?.toLocal() : null) ??
      timelineAt(ride['timeline'], 'pilot_arrived');
  if (arrived == null) return null;
  int n(String k, int d) {
    final v = ride[k];
    return v is num && v >= 0 ? v.toInt() : d;
  }

  final elapsed = now.difference(arrived).inSeconds;
  return WaitStatus(
    elapsedSeconds: elapsed < 0 ? 0 : elapsed,
    freeSeconds: n('freeWaitSeconds', 180),
    ratePaisePerMin: n('waitingPerMinutePaise', 100),
  );
}

/// 125 → "02:05".
String mmss(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}
