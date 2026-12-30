import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/rides/application/ride_session.dart';

enum RiderLogoutResult {
  /// A ride is live (requested … in_progress): nothing was called, the rider must finish / cancel it.
  blockedActiveRide,

  /// Server sign-out attempted, local session cleared, per-rider caches dropped.
  signedOut,
}

/// Safe rider logout: never while a ride is live (same rule as the pilot app), so tracking, SOS and
/// the pilot's contact are never lost mid-trip. Every sign-out goes through [run].
class RiderLogoutFlow {
  RiderLogoutFlow(this._ref);
  final Ref _ref;

  /// What the device already knows (instant; used before the confirm dialog).
  bool rideIsActive() => isLiveRide(_ref.read(rideSessionProvider).valueOrNull);

  /// [force]: the account was just deleted server-side (which the server refuses during a live ride),
  /// so a stale local ride must not keep the rider signed in to a closed account.
  Future<RiderLogoutResult> run({bool force = false}) async {
    if (!force) {
      // The last active-ride lookup failed (network glitch): ask once more, briefly, before letting go.
      // Offline / slow → logout proceeds; the server keeps the ride and it resumes after sign-in.
      if (_ref.read(rideSessionProvider).hasError) {
        await _ref
            .read(rideSessionProvider.notifier)
            .refreshActive()
            .timeout(const Duration(seconds: 3), onTimeout: () {});
      }
      if (rideIsActive()) return RiderLogoutResult.blockedActiveRide;
    }
    await _ref.read(authRepositoryProvider).logout();
    _ref.invalidate(authSessionProvider);
    _ref.invalidate(myPlacesProvider); // the next rider must never see this rider's recents
    _ref.invalidate(cachedMyPlacesProvider);
    _ref.invalidate(seenCouponsProvider);
    return RiderLogoutResult.signedOut;
  }
}

final riderLogoutFlowProvider = Provider<RiderLogoutFlow>(RiderLogoutFlow.new);
