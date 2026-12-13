import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/rides/data/ride_repository.dart';

/// True while the live-ride poll is failing (offline / timeout). The ride screen shows a quiet
/// "Reconnecting…" banner; the next successful poll clears it. The last known ride stays on screen.
final rideReconnectingProvider = StateProvider<bool>((ref) => false);

/// Ride statuses after which nothing more happens: polling stops and Home must not show an "Active ride".
const kTerminalRideStatuses = {
  'completed',
  'paid',
  'cancelled_by_rider',
  'cancelled_by_pilot',
  'cancelled_by_system',
  'no_pilot_found',
};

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

  /// App back from background: pick up a ride cancelled / completed (or started) while we were away.
  /// A ride we already hold is re-read by id, so the tracking screen shows its final state (rate, cancelled…)
  /// instead of vanishing; with nothing held, ask the server for the rider's active ride.
  Future<void> resync() async {
    final cur = state.valueOrNull;
    if (cur == null) return refreshActive();
    final status = cur['status'] as String?;
    if (status == null || kTerminalRideStatuses.contains(status)) return; // already final; the screen owns it
    final id = cur['id'] as String?;
    if (id == null) return refreshActive();
    await watch(id);
  }

  /// Bumped on every watch(); a poll tick from an older watch (e.g. a previous, already
  /// cancelled ride) must never write state or keep a timer alive.
  int _watchGen = 0;

  Future<void> watch(String rideId) async {
    _poll?.cancel();
    final gen = ++_watchGen;
    _ref.read(rideReconnectingProvider.notifier).state = false;

    Future<void> tick() async {
      if (gen != _watchGen) return;
      try {
        final ride = await _repo.get(rideId);
        if (gen != _watchGen || !mounted)
          return; // superseded while the request was in flight
        state = AsyncValue.data(ride);
        _ref.read(rideReconnectingProvider.notifier).state = false;
        final status = ride['status'] as String?;
        if (status == null || kTerminalRideStatuses.contains(status)) {
          _poll?.cancel();
        }
      } catch (_) {
        // Keep the last known ride on screen and say so, instead of failing silently.
        if (gen == _watchGen && mounted) _ref.read(rideReconnectingProvider.notifier).state = true;
      }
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
    // (the banner provider is app-scoped; a new session starts clean)
    super.dispose();
  }
}
