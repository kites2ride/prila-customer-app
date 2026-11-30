import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/domain/trip_format.dart';

class _FlakyRepo implements RideRepository {
  var failing = true;

  @override
  Future<Map<String, dynamic>> get(String id) async {
    if (failing) throw Exception('offline');
    return {'id': id, 'status': 'pilot_assigned'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('fare shown equals the charged paise (never a rounded rupee)', () {
    test('whole rupees stay whole', () {
      expect(inrExact(2500), '₹25');
      expect(rupeesExact(2500), '25');
    });
    test('paise are shown, not rounded away', () {
      expect(inrExact(2550), '₹25.50'); // was shown as ₹26 by (paise / 100).round()
      expect(inrExact(2549), '₹25.49');
      expect(rupeesExact(5050), '50.50');
    });
    test('null and negative are zero', () {
      expect(inrExact(null), '₹0');
      expect(inrExact(-100), '₹0');
    });
  });

  test('a failing live poll shows "reconnecting"; the next good poll clears it and keeps the ride', () async {
    final repo = _FlakyRepo();
    final c = ProviderContainer(overrides: [rideRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(c.dispose);

    await c.read(rideSessionProvider.notifier).watch('r1');
    expect(c.read(rideReconnectingProvider), isTrue);

    repo.failing = false;
    await c.read(rideSessionProvider.notifier).watch('r1');
    expect(c.read(rideReconnectingProvider), isFalse);
    expect(c.read(rideSessionProvider).valueOrNull?['status'], 'pilot_assigned');
  });
}
