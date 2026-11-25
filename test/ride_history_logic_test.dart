import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/features/rides/presentation/ride_history_tab.dart';

void main() {
  group('placeFromRide (used by Rebook)', () {
    test('reads lat/lng directly', () {
      final p = placeFromRide({'name': 'Bus stand', 'address': 'MG Road', 'lat': 17.4, 'lng': 78.5});
      expect(p?.name, 'Bus stand');
      expect(p?.lat, 17.4);
      expect(p?.lng, 78.5);
    });

    test('reads GeoJSON [lng, lat] as the backend stores it', () {
      final p = placeFromRide({
        'name': '',
        'address': 'Plot 4',
        'location': {'type': 'Point', 'coordinates': [78.5, 17.4]},
      });
      expect(p?.lat, 17.4);
      expect(p?.lng, 78.5);
      expect(p?.name, 'Plot 4'); // falls back to the address when the name is empty
    });

    test('missing / malformed coordinates → null (the Rebook button is hidden)', () {
      expect(placeFromRide(null), isNull);
      expect(placeFromRide({'name': 'x'}), isNull);
      expect(placeFromRide({'location': {'coordinates': [1]}}), isNull);
    });
  });

  test('service subtitle is optional, localized and length-limited', () {
    final t = ServiceTile.fromJson({
      'type': 'bike',
      'name': 'Bike Ride',
      'order': 1,
      'subtitle': {'en': 'Beat traffic', 'te': 'ట్రాఫిక్'},
    });
    expect(t.subtitle.resolve('te'), 'ట్రాఫిక్');
    expect(ServiceTile.fromJson({'type': 'auto', 'name': 'Auto', 'order': 2}).subtitle.isEmpty, isTrue);
    expect(ServiceTile.fromJson({'type': 'x', 'name': 'X', 'order': 3, 'subtitle': 'y' * 200}).subtitle.resolve('en').length, 40);
  });
}
