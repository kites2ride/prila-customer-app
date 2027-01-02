import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';

/// Deterministic per-offer key: `CODE:<expiry UTC ISO | evergreen>`. The server does not send a coupon id,
/// so the code stands in for it (codes are unique). A re-activated coupon with a new expiry date gets a new
/// key and counts as unseen again; evergreen offers (no expiry) only nudge once.
String couponSeenKey(CouponOffer o) =>
    '${o.code}:${o.expiresAt?.toUtc().toIso8601String() ?? 'evergreen'}';

/// Which offers the rider has already seen: shown once on the Home ticket, dismissed there (✕), or opened on the
/// Coupons page. Only the Home ticket uses this: seen offers stay in Wallet, the Account card and Confirm Ride
/// auto-apply.
class SeenCouponsStore {
  static const _key = 'seen_coupon_keys';

  /// Oldest keys beyond this are dropped so storage stays tiny. Twice the most offers the server can list (150),
  /// so an offer that is still live is not forgotten.
  static const maxKept = 300;

  static Future<Set<String>> load() async {
    try {
      return ((await SharedPreferences.getInstance()).getStringList(_key) ?? const <String>[]).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// [keys] in the order they were seen (oldest first).
  static Future<void> save(Set<String> keys) async {
    try {
      final kept = keys.skip(keys.length > maxKept ? keys.length - maxKept : 0).toList();
      await (await SharedPreferences.getInstance()).setStringList(_key, kept);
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

  /// Shown on Home during this visit. Saved at once (so the next app open starts without the ticket, even if
  /// the app is killed) but kept out of [state], so the ticket stays up until ✕, the Coupons page or [endVisit].
  final Set<String> _shown = {};

  /// The rider dismissed or opened [offers]: the ticket stops showing them now and on every later app open.
  /// Keys are never dropped because an offer is missing from today's list: weekday, daily-limit and city offers
  /// leave `/coupons/available` and come back, and must not count as new again.
  Future<void> markSeen(Iterable<CouponOffer> offers) async {
    await _ready;
    if (!mounted) return;
    final next = {...state!, for (final o in offers) couponSeenKey(o)};
    if (next.length == state!.length) return;
    state = next;
    await _save();
  }

  /// The ticket is on screen while [offers] are available: they get this one visit.
  Future<void> markShown(Iterable<CouponOffer> offers) async {
    await _ready;
    if (!mounted) return;
    final before = _shown.length;
    _shown.addAll(offers.map(couponSeenKey));
    if (_shown.length != before) await _save();
  }

  /// The rider left the app: what was shown is now seen, so coming back does not show it again.
  void endVisit() {
    if (_shown.isEmpty) return;
    state = {...state!, ..._shown};
    _shown.clear();
  }

  Future<void> _save() => SeenCouponsStore.save({...state!, ..._shown});
}
