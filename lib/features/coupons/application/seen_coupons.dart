import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';

/// Deterministic per-offer key: `CODE:<expiry UTC ISO | evergreen>`. The server does not send a coupon id,
/// so the code stands in for it (codes are unique). A re-activated coupon with a new expiry date gets a new
/// key and counts as unseen again; evergreen offers (no expiry) only nudge once.
String couponSeenKey(CouponOffer o) =>
    '${o.code}:${o.expiresAt?.toUtc().toIso8601String() ?? 'evergreen'}';

/// Which offers the rider has already seen (opened on the Coupons page) or dismissed (✕ on the Home ticket).
/// Only the Home ticket uses this: seen offers stay in Wallet, the Account card and Confirm Ride auto-apply.
class SeenCouponsStore {
  static const _key = 'seen_coupon_keys';

  static Future<Set<String>> load() async {
    try {
      return ((await SharedPreferences.getInstance()).getStringList(_key) ?? const <String>[]).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  static Future<void> save(Set<String> keys) async {
    try {
      await (await SharedPreferences.getInstance()).setStringList(_key, keys.toList()..sort());
    } catch (_) {
      // best effort: worst case the ticket shows once more
    }
  }

  /// Logout: the next rider on this phone starts with nothing seen.
  static Future<void> clear() async {
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (_) {}
  }
}

/// Null while the saved keys are loading (the ticket stays hidden meanwhile, so it never flashes).
final seenCouponsProvider = StateNotifierProvider<SeenCouponsController, Set<String>?>(
  (ref) => SeenCouponsController(),
);

class SeenCouponsController extends StateNotifier<Set<String>?> {
  SeenCouponsController() : super(null) {
    _ready = SeenCouponsStore.load().then((s) {
      if (mounted) state = s;
    });
  }
  late final Future<void> _ready;

  /// Marks [offers] seen. When [current] (the full latest `/coupons/available` list) is given, keys of
  /// offers that are no longer listed are dropped so storage stays tiny.
  Future<void> markSeen(Iterable<CouponOffer> offers, {List<CouponOffer>? current}) async {
    await _ready;
    if (!mounted) return;
    final next = {...?state, for (final o in offers) couponSeenKey(o)};
    if (current != null && current.isNotEmpty) {
      final live = {for (final o in current) couponSeenKey(o)};
      next.removeWhere((k) => !live.contains(k));
    }
    if (next.length == state!.length && next.containsAll(state!)) return;
    state = next;
    await SeenCouponsStore.save(next);
  }

  /// Prune only (nothing newly seen). An empty list is ignored: it may just be a failed call.
  Future<void> prune(List<CouponOffer> current) => markSeen(const [], current: current);
}
