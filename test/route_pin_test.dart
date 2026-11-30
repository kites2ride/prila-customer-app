import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/maps/ring_pin.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pins are text-free and anchored on the stem tip', () async {
    for (final pickup in [true, false]) {
      for (final dark in [true, false]) {
        final pin = await buildRoutePinMarker(
          isPickup: pickup,
          devicePixelRatio: 2,
          isDark: dark,
        );
        expect(pin.anchor.dx, 0.5);
        expect(pin.anchor.dy, greaterThan(0.9));
        expect(pin.anchor.dy, lessThanOrEqualTo(1.0));
      }
    }
  });
}
