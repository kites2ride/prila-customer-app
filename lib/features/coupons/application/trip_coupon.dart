import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/rides/data/ride_repository.dart' show kBookingPaymentMethod;

/// The facts of the trip on screen that decide whether a coupon applies. When any of them changes
/// (service, Shakthi choice, payment method, or the quote's fare) the coupon must be checked again.
class TripFacts {
  const TripFacts({
    required this.type,
    required this.farePaise,
    required this.shakthi,
    this.paymentMethod = kBookingPaymentMethod,
  });

  final String type;

  /// The quote's fare before any coupon (what the server will discount at booking).
  final int farePaise;
  final bool shakthi;
  final String paymentMethod;

  /// Same key = same trip as far as coupons are concerned.
  String get key => '$type|$paymentMethod|$shakthi|$farePaise';
}

/// A discount already sits in the quote (Student Free Ride, or an automatic offer): a coupon would be
/// refused with COUPON_STACKING_NOT_ALLOWED, so the Apply entry is disabled instead.
bool couponStackingBlocked(Map<String, dynamic> fare) =>
    ((fare['discountPaise'] as num?)?.toInt() ?? 0) > 0 ||
    (fare['couponCode'] is String && (fare['couponCode'] as String).isNotEmpty);

/// The offer to apply automatically when the rider picked none: the one with the highest saving the
/// server quoted for this fare (`discountPaise` > 0) among offers that apply. Ties keep the server's order.
/// [skip] holds codes the server already refused for this trip. Never computes a saving itself.
CouponOffer? bestAutoOffer(List<CouponOffer> offers, {Set<String> skip = const {}}) {
  CouponOffer? best;
  for (final o in offers) {
    final s = o.discountPaise ?? 0;
    if (s <= 0 || !o.applicable || skip.contains(o.code)) continue;
    if (best == null || s > best.discountPaise!) best = o;
  }
  return best;
}

sealed class CouponCheck {
  const CouponCheck();
}

/// The server still accepts the code for this trip (with its current saving).
class CouponKept extends CouponCheck {
  const CouponKept(this.quote);
  final CouponQuote quote;
}

/// The server no longer accepts the code: drop it and tell the rider why ([failure].code is a COUPON_* code).
class CouponCleared extends CouponCheck {
  const CouponCleared(this.code, this.failure);
  final String code;
  final AppFailure failure;
}

/// Could not be checked (no network): keep nothing applied for now and check again on the next change.
class CouponUnchecked extends CouponCheck {
  const CouponUnchecked();
}

/// Asks the server whether [code] still works for [trip]. Never computes a discount itself.
Future<CouponCheck> checkCoupon(
  CouponRepository repo,
  String code,
  TripFacts trip, {
  String? citySlug,
}) async {
  try {
    final q = await repo.validate(
      code: code,
      citySlug: citySlug,
      serviceType: trip.type,
      farePaise: trip.farePaise,
      paymentMethod: trip.paymentMethod,
      shakthiRequested: trip.shakthi,
    );
    return CouponKept(q);
  } catch (e) {
    final f = e is AppFailure ? e : const UnknownFailure();
    return f is NetworkFailure ? const CouponUnchecked() : CouponCleared(code, f);
  }
}
