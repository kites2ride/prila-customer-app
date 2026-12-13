import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';

/// The server's master switch for coupons. false (also while bootstrap is loading or failed) = no coupon
/// UI anywhere: Wallet, Confirm Ride and Home all key off this one value.
final couponsEnabledProvider = Provider<bool>(
  (ref) => ref.watch(bootstrapProvider).valueOrNull?.couponsEnabled ?? false,
);

/// Offers for Wallet and Home: no fare quote, so no per-trip saving. Empty when coupons are off or the
/// call fails (these surfaces never show an error for a missing list).
final availableCouponsProvider = FutureProvider.autoDispose<List<CouponOffer>>((ref) async {
  if (!ref.watch(couponsEnabledProvider)) return const [];
  final slug = ref.watch(bootstrapProvider).valueOrNull?.citySlug;
  try {
    return await ref.watch(couponRepositoryProvider).available(citySlug: slug);
  } catch (_) {
    return const [];
  }
});

