import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/rides/data/ride_repository.dart';

/// Facade: REST is source of truth; polling keeps UI in sync (socket optional later).
final rideSessionProvider =
    StateNotifierProvider<
      RideSessionController,
      AsyncValue<Map<String, dynamic>?>
    >((ref) => RideSessionController(ref));

class RideSessionController
    extends StateNotifier<AsyncValue<Map<String, dynamic>?>> {
  RideSessionController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;
  Timer? _poll;

  RideRepository get _repo => _ref.read(rideRepositoryProvider);

  Future<void> refreshActive() async {
    try {
      final ride = await _repo.active();
      state = AsyncValue.data(ride);
      _managePoll(ride);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Bumped on every watch(); a poll tick from an older watch (e.g. a previous, already
  /// cancelled ride) must never write state or keep a timer alive.
  int _watchGen = 0;

  Future<void> watch(String rideId) async {
    _poll?.cancel();
    final gen = ++_watchGen;

    Future<void> tick() async {
      if (gen != _watchGen) return;
      try {
        final ride = await _repo.get(rideId);
        if (gen != _watchGen || !mounted)
          return; // superseded while the request was in flight
        state = AsyncValue.data(ride);
        final status = ride['status'] as String?;
        if (status == null ||
            const {
              'completed',
              'paid',
              'cancelled_by_rider',
              'cancelled_by_pilot',
              'cancelled_by_system',
              'no_pilot_found',
            }.contains(status)) {
          _poll?.cancel();
        }
      } catch (_) {}
    }

    await tick();
    if (gen != _watchGen)
      return; // a newer watch() took over during the first fetch
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 2), (t) {
      if (gen != _watchGen) {
        t.cancel();
        return;
      }
      tick();
    });
  }

  void _managePoll(Map<String, dynamic>? ride) {
    _poll?.cancel();
    if (ride == null) return;
    final id = ride['id'] as String?;
    if (id != null) watch(id);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
