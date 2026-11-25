import 'dart:convert';

import 'package:customer/features/places/domain/place.dart';

/// Reads the `/places/mine` answer. Defensive on purpose: anything odd is skipped, never thrown.
/// Used for the network reply AND the on-device copy, so both are understood the same way.
MyPlaces parseMyPlaces(Object? raw) {
  if (raw is! Map) return const MyPlaces();
  final saved = (raw['saved'] as List? ?? const [])
      .whereType<Map>()
      .map((e) => SavedPlace.fromJson(e.cast<String, dynamic>()))
      .whereType<SavedPlace>()
      .toList();
  final recents = (raw['recents'] as List? ?? const [])
      .whereType<Map>()
      .where((e) => e['lat'] != null && e['lng'] != null)
      .map((e) => PlacePoint.fromJson(e.cast<String, dynamic>()))
      .toList();
  return MyPlaces(saved: saved, recents: recents);
}

/// The on-device copy of the last answer, so Home can show recent places the instant it opens
/// (the network then refreshes them quietly). Stored in secure storage: it is location history.
String encodeMyPlaces(MyPlaces p) => jsonEncode({
  'saved': [
    for (final s in p.saved) {'label': s.label.name, ...s.place.toJson()},
  ],
  'recents': [for (final r in p.recents) r.toJson()],
});

/// null when there is no copy yet or it is unreadable (never a crash).
MyPlaces? decodeMyPlaces(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    return parseMyPlaces(jsonDecode(raw));
  } catch (_) {
    return null;
  }
}
