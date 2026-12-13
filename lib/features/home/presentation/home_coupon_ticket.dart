import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/ui/promo_ticket_bar.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/domain/coupon_display.dart';
import 'package:customer/l10n/app_localizations.dart';

/// The top *unseen* offer `GET /coupons/available` returns, skipping a Student offer when a Student card is
/// already on Home. Null = nothing to show.
CouponOffer? homeTicketOffer(List<CouponOffer> offers, {bool hideStudent = false, Set<String> seen = const {}}) {
  for (final o in offers) {
    if (hideStudent && o.audience == 'students') continue;
    if (seen.contains(couponSeenKey(o))) continue;
    return o;
  }
  return null;
}

/// Slim floating coupon ticket for Home. Hidden when coupons are off, or every offer has been seen (opened on
/// the Coupons page) or dismissed with ✕ (saved on the phone, so it stays hidden across restarts). Tapping the body opens the Coupons page.
class HomeCouponTicket extends ConsumerWidget {
  const HomeCouponTicket({super.key, this.hideStudent = false});
  final bool hideStudent;

  /// Whether the ticket occupies space (Home pads its list by [PromoTicketBar.height] when true).
  static bool visible(WidgetRef ref, {bool hideStudent = false}) {
    if (!ref.watch(couponsEnabledProvider)) return false;
    final seen = ref.watch(seenCouponsProvider);
    if (seen == null) return false; // still loading the saved keys
    final offers = ref.watch(availableCouponsProvider).valueOrNull ?? const <CouponOffer>[];
    return homeTicketOffer(offers, hideStudent: hideStudent, seen: seen) != null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Drop saved keys of offers that are gone (a failed/empty answer is ignored).
    final latest = ref.watch(availableCouponsProvider).valueOrNull;
    if (latest != null && latest.isNotEmpty) {
      Future.microtask(() => ref.read(seenCouponsProvider.notifier).prune(latest)); // no-op when nothing changed
    }
    if (!visible(ref, hideStudent: hideStudent)) return const SizedBox.shrink();
    final all = ref.watch(availableCouponsProvider).requireValue;
    final offer = homeTicketOffer(all, hideStudent: hideStudent, seen: ref.watch(seenCouponsProvider)!)!;
    final l10n = AppLocalizations.of(context);
    final headline = l10n.couponTicketGet(couponHeadline(l10n, offer));
    return PromoTicketBar(
      key: const ValueKey('home-coupon-ticket'),
      headline: headline,
      semanticsLabel: '$headline. ${l10n.couponTicketDetails}',
      dismissLabel: l10n.close,
      onTap: () => context.push('/coupons'),
      onDismiss: () => ref.read(seenCouponsProvider.notifier).markSeen([offer], current: all),
    );
  }
}
