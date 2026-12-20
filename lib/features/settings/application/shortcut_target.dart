import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/places/domain/place.dart';

enum ShortcutKind { book, home, work, place, rides }

/// Where a launcher shortcut (pinned icon, long-press quick action or `prila://` link) should land.
/// One model for every entry point, so each is resolved the same way.
class ShortcutTarget {
  const ShortcutTarget(this.kind, {this.place});

  static const book = ShortcutTarget(ShortcutKind.book);
  static const home = ShortcutTarget(ShortcutKind.home);
  static const work = ShortcutTarget(ShortcutKind.work);
  static const rides = ShortcutTarget(ShortcutKind.rides);

  factory ShortcutTarget.place(PlacePoint p) =>
      ShortcutTarget(ShortcutKind.place, place: p);

  final ShortcutKind kind;
  final PlacePoint? place;

  /// Deep-link text is untrusted: strip control characters, trim and cap the length.
  static String sanitizeLabel(String raw, {int maxLength = 80}) {
    final clean = raw.replaceAll(RegExp(r'[\u0000-\u001F\u007F-\u009F]'), ' ').trim();
    return clean.length <= maxLength ? clean : clean.substring(0, maxLength).trimRight();
  }

  /// `prila://book`, `prila://book?type=home|work`, `prila://book?type=place&lat=..&lng=..&name=..`,
  /// `prila://rides`. Anything else is not ours (null).
  static ShortcutTarget? fromUri(Uri uri) {
    if (uri.scheme != 'prila') return null;
    if (uri.host == 'rides') return rides;
    if (uri.host != 'book') return null;
    final q = uri.queryParameters;
    switch (q['type']) {
      case 'home':
        return home;
      case 'work':
        return work;
      case 'place':
        final lat = double.tryParse(q['lat'] ?? '');
        final lng = double.tryParse(q['lng'] ?? '');
        if (lat == null || lng == null) return book;
        if (!lat.isFinite || !lng.isFinite || lat < -90 || lat > 90 || lng < -180 || lng > 180) {
          return book;
        }
        return ShortcutTarget.place(
          PlacePoint(
            name: sanitizeLabel(q['name'] ?? ''),
            address: sanitizeLabel(q['address'] ?? '', maxLength: 160),
            lat: lat,
            lng: lng,
          ),
        );
      default:
        return book;
    }
  }

  Uri toUri() => switch (kind) {
    ShortcutKind.book => Uri(scheme: 'prila', host: 'book'),
    ShortcutKind.home => Uri(
      scheme: 'prila',
      host: 'book',
      queryParameters: {'type': 'home'},
    ),
    ShortcutKind.work => Uri(
      scheme: 'prila',
      host: 'book',
      queryParameters: {'type': 'work'},
    ),
    ShortcutKind.place => Uri(
      scheme: 'prila',
      host: 'book',
      queryParameters: {
        'type': 'place',
        'lat': place!.lat.toString(),
        'lng': place!.lng.toString(),
        'name': place!.name,
        if (place!.address.isNotEmpty) 'address': place!.address,
      },
    ),
    ShortcutKind.rides => Uri(scheme: 'prila', host: 'rides'),
  };

  /// Long-press quick action type ids.
  String get quickActionType => switch (kind) {
    ShortcutKind.book => 'book',
    ShortcutKind.home => 'ride_home',
    ShortcutKind.work => 'ride_work',
    ShortcutKind.place => 'book',
    ShortcutKind.rides => 'your_rides',
  };

  static ShortcutTarget? fromQuickActionType(String type) => switch (type) {
    'book' => book,
    'ride_home' => home,
    'ride_work' => work,
    'your_rides' => rides,
    _ => null,
  };

  /// Drop for this target given the rider's places; null when it no longer exists (or is not a drop).
  PlacePoint? resolveDrop(MyPlaces? mine) {
    switch (kind) {
      case ShortcutKind.home:
        return mine?.savedFor(SavedLabel.home)?.place;
      case ShortcutKind.work:
        return mine?.savedFor(SavedLabel.work)?.place;
      case ShortcutKind.place:
        final p = place;
        if (p == null || mine == null) return null;
        for (final r in mine.recents) {
          if (r.sameSpot(p)) return r;
        }
        return null;
      case ShortcutKind.book:
      case ShortcutKind.rides:
        return null;
    }
  }
}

/// A shortcut that arrived while nobody was signed in (or before Home was up). Kept in memory only and
/// resumed by Home once the rider is in; never persisted.
final pendingShortcutProvider = StateProvider<ShortcutTarget?>((ref) => null);
