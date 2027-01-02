import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/rides/application/ride_session.dart';

enum RiderLogoutResult {
  /// A ride is live (requested … in_progress): nothing was called, the rider must finish / cancel it.
  blockedActiveRide,

  /// The live-ride check got no answer (offline, timeout, server error): still signed in, nothing was called.
  checkFailed,

  /// Server sign-out attempted, local session cleared, per-rider caches dropped.
  signedOut,
}

/// Safe rider logout: never while a ride is live (same rule as the pilot app), so tracking, SOS and
/// the pilot's contact are never lost mid-trip. Only the server's "no live ride" lets a signed-in rider
/// out. Every sign-out the rider asks for goes through [run].
class RiderLogoutFlow {
  RiderLogoutFlow(this._ref);
  final Ref _ref;

  static const checkTimeout = Duration(seconds: 5);

  /// What the device already knows (instant).
  bool rideIsActive() => isLiveRide(_ref.read(rideSessionProvider).valueOrNull);

  Future<bool> _signedIn() => _ref.read(authRepositoryProvider).hasSession();

  /// A ride this device already knows about refuses the logout (no network; used before the confirm
  /// dialog). Not once the session is over: that ride can no longer be updated or finished here.
  Future<bool> blockedByKnownRide() async => rideIsActive() && await _signedIn();

  /// Null = go ahead: the server says there is no live ride, or the session is already over (nothing left
  /// to protect, and the rider must not be stuck signed in).
  Future<RiderLogoutResult?> _refusal() async {
    if (!await _signedIn()) return null;
    if (rideIsActive()) return RiderLogoutResult.blockedActiveRide;
    try {
      // A live ride found here is applied to the session, so Home shows it and the rider can return to it.
      final ride = await _ref.read(rideSessionProvider.notifier).fetchActive().timeout(checkTimeout);
      return isLiveRide(ride) || rideIsActive() ? RiderLogoutResult.blockedActiveRide : null;
    } catch (e) {
      if (e is UnauthorizedFailure || (e is AppFailure && e.code == 'ACCOUNT_SUSPENDED')) return null;
      // The server rejected the refresh token during the check: the session was cleared meanwhile.
      if (!await _signedIn()) return null;
      return rideIsActive() ? RiderLogoutResult.blockedActiveRide : RiderLogoutResult.checkFailed;
    }
  }

  /// [force]: the account was just deleted server-side (which the server refuses during a live ride),
  /// so a stale local ride must not keep the rider signed in to a closed account.
  Future<RiderLogoutResult> run({bool force = false}) async {
    if (!force) {
      final refusal = await _refusal();
      if (refusal != null) return refusal;
    }
    await _ref.read(authRepositoryProvider).logout();
    unawaited(_ref.read(pickerCacheProvider).sweep());
    _ref.invalidate(authSessionProvider);
    _ref.invalidate(myPlacesProvider); // the next rider must never see this rider's recents
    _ref.invalidate(cachedMyPlacesProvider);
    _ref.invalidate(seenCouponsProvider);
    return RiderLogoutResult.signedOut;
  }
}

final riderLogoutFlowProvider = Provider<RiderLogoutFlow>(RiderLogoutFlow.new);
