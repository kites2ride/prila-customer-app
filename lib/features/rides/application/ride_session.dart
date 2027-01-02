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

/// A ride that is still going (requested … in_progress): same rule as Home's "Active ride" banner.
/// The session keeps a finished ride after polling stops, so "something held" is not enough.
bool isLiveRide(Map<String, dynamic>? ride) =>
    ride != null && !kTerminalRideStatuses.contains(ride['status'] as String?);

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

  /// True when [incoming] is an older snapshot of the SAME ride than [current] (by `updatedAt`).
  /// Equal timestamps are accepted (idempotent); a different ride, or a missing / unreadable
  /// timestamp on either side, is never rejected.
  static bool isStale(Map<String, dynamic>? current, Map<String, dynamic>? incoming) {
    if (current == null || incoming == null) return false;
    if (current['id'] == null || current['id'] != incoming['id']) return false;
    final cur = DateTime.tryParse('${current['updatedAt']}');
    final inc = DateTime.tryParse('${incoming['updatedAt']}');
    if (cur == null || inc == null) return false;
    return inc.isBefore(cur);
  }

  /// Single entry for any ride snapshot (REST poll, active lookup, push payload carrying a ride).
  /// A slow in-flight response older than what is applied is dropped, so the UI never steps backward.
  /// Returns whether the snapshot was applied.
  bool applySnapshot(Map<String, dynamic>? ride) {
    if (!mounted) return false;
    if (isStale(state.valueOrNull, ride)) return false;
    state = AsyncValue.data(ride);
    return true;
  }

  /// Asks the server for the rider's live ride and applies the answer. Throws when there is no answer (the
  /// state is then untouched), so a caller can tell "no ride" (null) from "could not check".
  Future<Map<String, dynamic>?> fetchActive() async {
    final ride = await _repo.active();
    // Older than what is shown: applySnapshot keeps the newer state and its poll.
    if (mounted && applySnapshot(ride)) _managePoll(ride);
    return ride;
  }

  /// [fetchActive] for the UI: a failure lands in the state as an error instead of being thrown.
  Future<void> refreshActive() async {
    try {
      await fetchActive();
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
        _ref.read(rideReconnectingProvider.notifier).state = false; // the network answered
        if (!applySnapshot(ride)) return; // stale (out-of-order) response: ignore it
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

  /// Stops polling and invalidates any `tick()` already in flight, so its late answer can never write
  /// over what we just applied (a cancelled ride, or "no active ride").
  void _stopWatching() {
    _poll?.cancel();
    _poll = null;
    _watchGen++;
    _ref.read(rideReconnectingProvider.notifier).state = false;
  }

  /// The ride ended on this device (e.g. the rider's own cancel succeeded): mark it finished locally
  /// instead of waiting for a round-trip. Polling stops and an in-flight poll is dropped. Map, pickup and
  /// drop stay, so a screen still fading out never redraws empty, and Home treats it as ended at once
  /// (`kTerminalRideStatuses`). A different ride, or nothing held, is left alone.
  void markTerminalLocal(String rideId, String status) {
    if (!mounted) return;
    _stopWatching();
    final cur = state.valueOrNull;
    if (cur == null || cur['id'] != rideId) return;
    state = AsyncValue.data({
      ...cur,
      'status': status,
      // Newer than any snapshot already sent, so a stray older response is rejected by isStale().
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  void _managePoll(Map<String, dynamic>? ride) {
    if (ride == null) {
      _stopWatching(); // an in-flight tick from the old watch() must not bring the ride back
      return;
    }
    _poll?.cancel();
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
