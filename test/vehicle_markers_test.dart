import 'dart:async' as async;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';
import 'package:customer/core/maps/vehicle_marker_factory.dart';
import 'package:customer/features/rides/application/nearby_pilots_poller.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('shortest turn crosses north the short way', () {
    expect(AnimatedVehicleMarkerController.shortestDelta(355, 5), 10);
    expect(AnimatedVehicleMarkerController.shortestDelta(5, 355), -10);
    expect(AnimatedVehicleMarkerController.shortestDelta(90, 270).abs(), 180);
  });

  test('normalizeVehicleType falls back to bike', () {
    expect(normalizeVehicleType('Auto'), 'auto');
    expect(normalizeVehicleType('logistics'), 'logistics');
    expect(normalizeVehicleType('cab'), 'bike');
    expect(normalizeVehicleType(null), 'bike');
  });

  test('parseNearby skips malformed rows and never invents vehicles', () {
    final v = NearbyPilotsRepository.parseNearby({
      'pilots': [
        {'id': 'a', 'lat': 17.9, 'lng': 79.5, 'heading': 90, 'vehicleType': 'auto'},
        {'id': 'b', 'lat': 'x', 'lng': 79.5},
        {'lat': 1, 'lng': 2},
      ],
    });
    expect(v.length, 1);
    expect(v.single.vehicleType, 'auto');
    expect(NearbyPilotsRepository.parseNearby(null), isEmpty);
    expect(NearbyPilotsRepository.parseNearby({'pilots': 5}), isEmpty);
  });

  testWidgets('ignores an older fix and snaps to the newest after resume', (tester) async {
    late AnimatedVehicleMarkerController c;
    await tester.pumpWidget(
      _Host(onReady: (vsync) {
        c = AnimatedVehicleMarkerController(vsync: vsync, onChanged: () {});
      }),
    );
    addTearDown(() => c.dispose());
    VehicleFix fix(double lat, int sec) => VehicleFix(
      id: 'p',
      position: LatLng(lat, 79.0),
      vehicleType: 'bike',
      at: DateTime.utc(2026, 1, 1, 10, 0, sec),
    );

    c.update([fix(17.000, 10)]);
    c.update([fix(17.001, 12)]);
    await tester.pump(const Duration(milliseconds: 100));
    c.update([fix(17.500, 11)]); // older than 10:00:12: out of order
    expect(c.vehicles.single.position.latitude, lessThan(17.002));
    c.update([fix(17.001, 12)]); // same timestamp: no glide restart, still one vehicle
    expect(c.vehicles.length, 1);

    c.snap(); // app resumed: finish at the latest target at once
    expect(c.vehicles.single.position.latitude, closeTo(17.001, 1e-9));
    expect(c.settled, isTrue);

    c.update([fix(17.010, 20)]); // first newer fix after resume appears in place
    expect(c.vehicles.single.position.latitude, closeTo(17.010, 1e-9));
    c.update([fix(17.020, 22)]); // afterwards it glides again
    expect(c.settled, isFalse);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3)); // let the glide finish
  });

  testWidgets('glides to the new fix, turns the short way, derives bearing', (
    tester,
  ) async {
    var changes = 0;
    late AnimatedVehicleMarkerController c;
    await tester.pumpWidget(
      _Host(onReady: (vsync) {
        c = AnimatedVehicleMarkerController(vsync: vsync, onChanged: () => changes++);
      }),
    );
    addTearDown(() => c.dispose());

    c.update([
      const VehicleFix(
        id: 'p',
        position: LatLng(17.0, 79.0),
        vehicleType: 'bike',
        heading: 355,
      ),
    ]);
    expect(c.vehicles.single.heading, 355);

    c.update([
      const VehicleFix(
        id: 'p',
        position: LatLng(17.001, 79.0),
        vehicleType: 'bike',
        heading: 5,
      ),
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    final mid = c.vehicles.single;
    expect(mid.position.latitude, closeTo(17.0005, 0.0001));
    // halfway through a +10° turn, never swinging backwards through 180°
    expect(mid.heading, closeTo(0, 1.5));
    await tester.pump(const Duration(milliseconds: 900));
    expect(c.vehicles.single.position.latitude, closeTo(17.001, 1e-6));
    expect(c.vehicles.single.heading, closeTo(5, 1e-6));

    // no heading from server → bearing from movement (due east = 90°)
    c.update([
      const VehicleFix(
        id: 'p',
        position: LatLng(17.001, 79.001),
        vehicleType: 'bike',
      ),
    ]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2000));
    expect(c.vehicles.single.heading, closeTo(90, 1));

    // missing from the next batch → removed; clear() empties
    c.update(const []);
    expect(c.isEmpty, isTrue);
    expect(changes, greaterThan(0));
  });

  test('poller drops a response that arrives after the service changed', () async {
    final results = <String>[];
    final pending = <String, Completer>{};
    final p = NearbyPilotsPoller(
      interval: const Duration(hours: 1),
      fetch: (lat, lng, type) {
        final c = Completer<List<VehicleFix>>();
        pending[type] = c;
        return c.future;
      },
      onResult: (l) => results.add(l.map((e) => e.vehicleType).join()),
    );
    addTearDown(p.stop);
    p.start(const LatLng(17, 79), 'bike');
    p.start(const LatLng(17, 79), 'auto'); // rider switched
    (pending['bike']! as Completer<List<VehicleFix>>).complete([
      const VehicleFix(id: '1', position: LatLng(17, 79), vehicleType: 'bike'),
    ]);
    (pending['auto']! as Completer<List<VehicleFix>>).complete([
      const VehicleFix(id: '2', position: LatLng(17, 79), vehicleType: 'auto'),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(results, ['auto']);
  });

  test('factory caches one descriptor per type and dpr', () async {
    VehicleMarkerFactory.clearCache();
    expect(VehicleMarkerFactory.cached('bike', 2), isNull);
    await VehicleMarkerFactory.preload(2);
    for (final t in kVehicleTypes) {
      expect(VehicleMarkerFactory.cached(t, 2), isNotNull);
    }
    expect(
      identical(
        await VehicleMarkerFactory.load('auto', 2),
        await VehicleMarkerFactory.load('auto', 2),
      ),
      isTrue,
    );
  });
}

class Completer<T> {
  final _c = async.Completer<T>();
  Future<T> get future => _c.future;
  void complete(T v) => _c.complete(v);
}

class _Host extends StatefulWidget {
  const _Host({required this.onReady});
  final void Function(TickerProvider) onReady;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    widget.onReady(this);
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}
