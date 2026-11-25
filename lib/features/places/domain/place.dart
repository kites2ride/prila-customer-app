import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';

/// A resolved point the rider can be picked up from / dropped at.
class PlacePoint {
  const PlacePoint({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String address;
  final double lat;
  final double lng;

  LatLng get latLng => LatLng(lat, lng);

  /// Same spot (~11 m grid) — used to de-duplicate recents/saved.
  bool sameSpot(PlacePoint o) =>
      (lat * 1e4).round() == (o.lat * 1e4).round() &&
      (lng * 1e4).round() == (o.lng * 1e4).round();

  factory PlacePoint.fromJson(Map<String, dynamic> j) => PlacePoint(
    name: (j['name'] as String?)?.trim().isNotEmpty == true
        ? j['name'] as String
        : (j['address'] as String? ?? ''),
    address: j['address'] as String? ?? '',
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'lat': lat,
    'lng': lng,
  };
}

/// Straight-line metres between two points.
double metersBetween(double lat1, double lng1, double lat2, double lng2) {
  const rad = math.pi / 180;
  final dLat = (lat2 - lat1) * rad;
  final dLng = (lng2 - lng1) * rad;
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1 * rad) *
          math.cos(lat2 * rad) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * 6371000 * math.asin(math.sqrt(h.toDouble()));
}

/// Top recent trips for Home. [raw] must be newest first (the server's order). Skips 0/0 points and
/// keeps only the newest of entries within [sameWithinM] metres of each other, capped at [max].
List<PlacePoint> recentTrips(
  List<PlacePoint> raw, {
  int max = 2,
  double sameWithinM = 50,
}) {
  final out = <PlacePoint>[];
  for (final p in raw) {
    if (out.length >= max) break;
    if (p.lat == 0 || p.lng == 0) continue;
    if (out.any(
      (o) => metersBetween(o.lat, o.lng, p.lat, p.lng) <= sameWithinM,
    ))
      continue;
    out.add(p);
  }
  return out;
}

/// Two display lines for a recent trip.
typedef DemoDestination = ({String title, String subtitle});

/// TODO: Replace with Google Geocoding reverse-lookup once Cloud Console is enabled.
/// Until then, trips saved without a real name ("Pinned location" / "Current location" / blank) get a
/// clean demo label so the 2-line card always looks complete.
DemoDestination formatDemoDestination(PlacePoint trip) {
  bool isPlaceholder(String s) {
    final t = s.trim().toLowerCase();
    return t.isEmpty || t == 'pinned location' || t == 'current location';
  }

  // Trips saved before the server stripped Plus Codes ("692V+94P") must still read as places.
  final name = stripPlusCode(trip.name);
  final title = isPlaceholder(name) ? 'Drop-off location' : name;
  var addr = stripPlusCode(trip.address);
  // "Police Station" + "Police Station, Huzurabad" → show only "Huzurabad".
  final lead = '${title.toLowerCase()},';
  if (addr.toLowerCase().startsWith(lead))
    addr = addr.substring(lead.length).trim();
  final subtitle =
      addr.isNotEmpty &&
          addr.toLowerCase() != title.toLowerCase() &&
          !isPlaceholder(addr)
      ? addr
      : 'From Current location • ${trip.lat.toStringAsFixed(4)}, ${trip.lng.toStringAsFixed(4)}';
  return (title: title, subtitle: subtitle);
}

final _leadingPlusCode = RegExp(
  r'^[23456789CFGHJMPQRVWX]{4,8}\+[23456789CFGHJMPQRVWX]{2,3}\s*(?:,\s*|\s+|$)',
  caseSensitive: false,
);

/// "695V+5WG Bus Stand, Karimnagar" → "Bus Stand, Karimnagar"; a bare code → "".
String stripPlusCode(String s) =>
    s.trim().replaceFirst(_leadingPlusCode, '').trim();

enum SavedLabel { home, work }

class SavedPlace {
  const SavedPlace({required this.label, required this.place});
  final SavedLabel label;
  final PlacePoint place;

  static SavedPlace? fromJson(Map<String, dynamic> j) {
    final label = switch (j['label']) {
      'home' => SavedLabel.home,
      'work' => SavedLabel.work,
      _ => null,
    };
    if (label == null || j['lat'] == null || j['lng'] == null) return null;
    return SavedPlace(label: label, place: PlacePoint.fromJson(j));
  }
}

class MyPlaces {
  const MyPlaces({this.saved = const [], this.recents = const []});
  final List<SavedPlace> saved;
  final List<PlacePoint> recents;

  SavedPlace? savedFor(SavedLabel l) {
    for (final s in saved) {
      if (s.label == l) return s;
    }
    return null;
  }
}

enum SuggestionSource { landmark, google }

/// Search result. Landmarks carry coordinates; Google results need a /maps/place lookup.
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.source,
    required this.mainText,
    required this.secondaryText,
    this.placeId,
    this.lat,
    this.lng,
  });

  final SuggestionSource source;
  final String mainText;
  final String secondaryText;
  final String? placeId;
  final double? lat;
  final double? lng;

  bool get isResolved => lat != null && lng != null;

  PlacePoint? get resolved => isResolved
      ? PlacePoint(name: mainText, address: secondaryText, lat: lat!, lng: lng!)
      : null;

  factory PlaceSuggestion.fromJson(Map<String, dynamic> j) => PlaceSuggestion(
    source: j['source'] == 'landmark'
        ? SuggestionSource.landmark
        : SuggestionSource.google,
    mainText: j['mainText'] as String? ?? '',
    secondaryText: j['secondaryText'] as String? ?? '',
    placeId: j['placeId'] as String?,
    lat: (j['lat'] as num?)?.toDouble(),
    lng: (j['lng'] as num?)?.toDouble(),
  );
}
