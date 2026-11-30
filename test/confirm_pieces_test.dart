import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/config/bootstrap_models.dart';

void main() {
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
