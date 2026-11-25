import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/places/domain/place.dart';

PlacePoint p(String name, double lat, double lng, {String? address}) =>
    PlacePoint(
      name: name,
      address: address ?? '$name addr',
      lat: lat,
      lng: lng,
    );

void main() {
  test('keeps newest-first order and caps at 2', () {
    final out = recentTrips([
      p('A', 17.1, 79.1),
      p('B', 17.2, 79.2),
      p('C', 17.3, 79.3),
    ]);
    expect(out.map((e) => e.name), ['A', 'B']);
  });

  test('placeholder-named trips are kept; 0/0 points are skipped', () {
    final out = recentTrips([
      p('Pinned location', 17.1, 79.1),
      p('Null Island', 0, 0),
      p('Current location', 17.2, 79.2),
    ]);
    expect(out.map((e) => e.name), ['Pinned location', 'Current location']);
  });

  test('drops within 50 m collapse to the newest', () {
    final out = recentTrips([
      p('Bus Stand', 17.97, 79.6),
      p('Cafe', 17.97003, 79.60003),
      p('College', 18.02, 79.53),
    ]);
    expect(out.map((e) => e.name), ['Bus Stand', 'College']);
    // ~111 m apart is NOT the same place
    expect(
      recentTrips([p('A', 17.0, 79.0), p('B', 17.001, 79.0)]),
      hasLength(2),
    );
  });

  test('new rider: nothing to show', () {
    expect(recentTrips(const []), isEmpty);
  });

  group('formatDemoDestination', () {
    test('old trips: plus codes are stripped and a repeated name is not shown twice', () {
      final a = formatDemoDestination(
        p(
          'Police Station',
          18.2,
          79.4,
          address: 'Police Station, Huzurabad, Telangana',
        ),
      );
      expect(a.title, 'Police Station');
      expect(a.subtitle, 'Huzurabad, Telangana');
      final b = formatDemoDestination(
        p(
          'HUZURABAD MUNICIPALITY',
          18.2,
          79.4,
          address: '695V+5WG Bus Stand, Karimnagar',
        ),
      );
      expect(b.subtitle, 'Bus Stand, Karimnagar');
      final c = formatDemoDestination(
        p('692V+94P', 18.2, 79.4, address: '692V+94P'),
      );
      expect(c.title, 'Drop-off location');
    });

    test('real name + address', () {
      final d = formatDemoDestination(
        p('Bus Stand', 17.97, 79.6, address: 'Hanamkonda'),
      );
      expect(d.title, 'Bus Stand');
      expect(d.subtitle, 'Hanamkonda');
    });

    test('placeholder / blank name becomes a demo label with a coordinate subtitle', () {
      for (final n in ['Pinned location', 'current location', '  ']) {
        final d = formatDemoDestination(p(n, 16.7488, 78.0035, address: ''));
        expect(d.title, 'Drop-off location');
        expect(d.subtitle, 'From Current location • 16.7488, 78.0035');
      }
    });

    test(
      'a real name without an address still gets a complete second line',
      () {
        final d = formatDemoDestination(
          p('Station', 16.7488, 78.0035, address: ''),
        );
        expect(d.title, 'Station');
        expect(d.subtitle, contains('16.7488, 78.0035'));
      },
    );
  });
}
