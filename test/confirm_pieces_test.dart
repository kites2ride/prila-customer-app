import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/maps/ring_pin.dart';

void main() {
  group('shortPinLabel (map pill text)', () {
    test('short names are untouched', () {
      expect(shortPinLabel('Huzurabad'), 'Huzurabad');
      expect(shortPinLabel('  Police Station  '), 'Police Station');
    });
    test('exactly 14 characters stays whole', () {
      expect(shortPinLabel('12345678901234'), '12345678901234');
    });
    test('longer than 14 → first 14 characters + "..."', () {
      expect(
        shortPinLabel('Huzurabad Municipality Office'),
        'Huzurabad Muni...',
      );
    });
    test('a space at the cut is not kept', () {
      expect(shortPinLabel('Kazipet Railway Station'), 'Kazipet Railwa...');
      expect(shortPinLabel('Hanamkonda Bus Station'), 'Hanamkonda Bus...');
    });
  });

  group('ServiceTile.capacity (server-driven seats)', () {
    test('parsed when the server sends it', () {
      final t = ServiceTile.fromJson({
        'type': 'auto',
        'name': 'Auto Ride',
        'order': 2,
        'capacity': 3,
      });
      expect(t.capacity, 3);
    });
    test('null when missing or garbage → the app shows no seat count', () {
      expect(
        ServiceTile.fromJson({'type': 'bike', 'name': 'Bike', 'order': 1})
            .capacity,
        isNull,
      );
      expect(
        ServiceTile.fromJson({
          'type': 'bike',
          'name': 'Bike',
          'order': 1,
          'capacity': 'x',
        }).capacity,
        isNull,
      );
    });
  });
}
