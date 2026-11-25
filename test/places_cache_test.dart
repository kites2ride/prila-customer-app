import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/places/data/places_cache.dart';
import 'package:customer/features/places/domain/place.dart';

void main() {
  const home = PlacePoint(
    name: 'Home',
    address: 'Huzurabad, Telangana',
    lat: 18.2,
    lng: 79.42,
  );
  const bus = PlacePoint(
    name: 'Bus stand',
    address: 'Hanamkonda',
    lat: 17.98,
    lng: 79.55,
  );

  group('on-device copy of recent places', () {
    test(
      'what we save is exactly what we get back (saved places + recents)',
      () {
        final original = MyPlaces(
          saved: const [SavedPlace(label: SavedLabel.home, place: home)],
          recents: const [bus, home],
        );
        final back = decodeMyPlaces(encodeMyPlaces(original))!;
        expect(back.saved.single.label, SavedLabel.home);
        expect(back.saved.single.place.name, 'Home');
        expect(back.recents.map((r) => r.name), ['Bus stand', 'Home']);
        expect(back.recents.first.lat, 17.98);
      },
    );

    test('no copy yet, or an unreadable one → null, never a crash', () {
      expect(decodeMyPlaces(null), isNull);
      expect(decodeMyPlaces(''), isNull);
      expect(decodeMyPlaces('not json {'), isNull);
    });

    test('odd content is skipped rather than thrown', () {
      final p = parseMyPlaces({
        'saved': [
          {'label': 'gym', 'lat': 1, 'lng': 2}, // unknown label
          'junk',
          {
            'label': 'work',
            'name': 'Office',
            'address': 'x',
            'lat': 17.9,
            'lng': 79.6,
          },
        ],
        'recents': [
          {'name': 'No coordinates', 'address': 'x'}, // dropped: nowhere to go
          {'name': 'Fine', 'address': 'y', 'lat': 17.97, 'lng': 79.59},
          42,
        ],
      });
      expect(p.saved.map((s) => s.label), [SavedLabel.work]);
      expect(p.recents.map((r) => r.name), ['Fine']);
      expect(parseMyPlaces(null).recents, isEmpty);
      expect(parseMyPlaces('nope').saved, isEmpty);
    });
  });
}
