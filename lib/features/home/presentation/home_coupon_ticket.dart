import 'dart:async';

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

/// Slim floating coupon ticket for Home, shown for ONE app visit: once it has been on screen it stays until ✕, the
/// Coupons page or leaving the app, and does not come back (saved on the phone) until a new or re-dated coupon
/// appears. Hidden when coupons are off. Tapping the body opens the Coupons page.
class HomeCouponTicket extends ConsumerStatefulWidget {
  const HomeCouponTicket({super.key, this.hideStudent = false});
  final bool hideStudent;

  /// Whether the ticket occupies space (Home pads its list by [PromoTicketBar.height] when true).
  static bool visible(WidgetRef ref, {bool hideStudent = false}) {
    if (!ref.watch(couponsEnabledProvider)) return false;
    // Both watched before any return, so the saved keys and the offers load side by side.
    final seen = ref.watch(seenCouponsProvider);
    final offers = ref.watch(availableCouponsProvider).valueOrNull ?? const <CouponOffer>[];
    if (seen == null) return false; // still loading the saved keys
    return homeTicketOffer(offers, hideStudent: hideStudent, seen: seen) != null;
  }

  @override
  ConsumerState<HomeCouponTicket> createState() => _HomeCouponTicketState();
}

class _HomeCouponTicketState extends ConsumerState<HomeCouponTicket> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Paused = really left the app; the notification shade or a permission dialog only makes it inactive.
    _lifecycle = AppLifecycleListener(onPause: () => ref.read(seenCouponsProvider.notifier).endVisit());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Another tab, or a page / sheet on top of Home: built, but the rider is not looking at it.
    final onScreen = Visibility.of(context) && (ModalRoute.isCurrentOf(context) ?? true);
    if (!HomeCouponTicket.visible(ref, hideStudent: widget.hideStudent)) return const SizedBox.shrink();
    final all = ref.watch(availableCouponsProvider).requireValue;
    final offer = homeTicketOffer(all, hideStudent: widget.hideStudent, seen: ref.watch(seenCouponsProvider)!)!;
    // All of today's offers share this one visit; otherwise the next one would pop up on the next app open.
    if (onScreen) unawaited(ref.read(seenCouponsProvider.notifier).markShown(all));
    final l10n = AppLocalizations.of(context);
    final headline = l10n.couponTicketGet(couponHeadline(l10n, offer));
    return PromoTicketBar(
      key: const ValueKey('home-coupon-ticket'),
      headline: headline,
      semanticsLabel: '$headline. ${l10n.couponTicketDetails}',
      dismissLabel: l10n.close,
      onTap: () => context.push('/coupons'),
      onDismiss: () => ref.read(seenCouponsProvider.notifier).markSeen(all),
    );
  }
}
