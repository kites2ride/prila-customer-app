import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/success_check.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Localised name of one fare line (shared with the trip receipt).
String fareLineLabel(AppLocalizations l10n, FareLineKind k) => switch (k) {
  FareLineKind.base => l10n.baseFare,
  FareLineKind.distance => l10n.distanceFare,
  FareLineKind.time => l10n.timeFare,
  FareLineKind.waiting => l10n.waitingFare,
  FareLineKind.boost => l10n.fareBoost,
  FareLineKind.discount => l10n.promoDiscount,
  FareLineKind.platform => l10n.platformFee,
  FareLineKind.cancelDues => l10n.earlierCancelFee,
};

/// End of the trip: ONE bold number (what to pay and how), then the promo story, then the lines.
///
/// Everything comes from the ride the server already returned: [ride]['fare'] holds the itemised
/// lines, the promo discount and the total. Nothing is calculated here; the total is the server's
/// `totalPaise` (already net of the promo), so rider and pilot always see the same amount.
class RideCompleteView extends StatelessWidget {
  const RideCompleteView({
    super.key,
    required this.ride,
    required this.onRate,
    this.adBanner,
    required this.onDone,
  });

  final Map<String, dynamic> ride;

  /// Null when the rider has already rated (no second rating prompt).
  final VoidCallback? onRate;

  /// Optional sponsored banner (POST_RIDE), shown under the fare breakdown.
  final Widget? adBanner;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;

    final fare = (ride['fare'] as Map?)?.cast<String, dynamic>() ?? const {};
    final totalPaise =
        ((fare['totalPaise'] ?? ride['fareTotalPaise']) as num?)?.toInt() ?? 0;
    final discountPaise = (fare['discountPaise'] as num?)?.toInt() ?? 0;
    // The ride's own coupon snapshot (fare.couponCode, or the top-level couponCode) names the code on the receipt.
    final code = ((fare['couponCode'] ?? ride['couponCode']) as String?)
        ?.trim();
    final lines = fareLines(fare);
    final upi = ride['paymentMethod']?.toString() == 'upi';
    final paid =
        ride['status'] == 'paid' || ride['paymentStatus']?.toString() == 'paid';
    final amount = inrExact(totalPaise);

    final String payLine = paid
        ? l10n.paidAmount(amount)
        : (upi ? l10n.payUpiAmount(amount) : l10n.payCashAmount(amount));

    return Scaffold(
      body: SafeArea(
        child: PrilaFormLayout(
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.lg,
            PrilaSpace.xxl,
            PrilaSpace.lg,
            PrilaSpace.lg,
          ),
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (onRate != null) ...[
                PrilaButton(
                  pill: true,
                  minHeight: 52,
                  label: l10n.rateRide,
                  onPressed: onRate,
                ),
                const SizedBox(height: PrilaSpace.sm),
              ],
              PrilaButton(
                pill: true,
                minHeight: 52,
                kind: onRate != null
                    ? PrilaButtonKind.secondary
                    : PrilaButtonKind.primary,
                label: l10n.doneAction,
                onPressed: onDone,
              ),
            ],
          ),
          children: [
            Center(child: const SuccessCheck(size: 64)),
            const SizedBox(height: PrilaSpace.md),
            Semantics(
              header: true,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  l10n.statusCompleted,
                  textAlign: TextAlign.center,
                  style: text.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: PrilaSpace.lg),
            // The one number riders and pilots must agree on.
            Semantics(
              container: true,
              label: payLine,
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: double.infinity,
                    // Shrinks instead of wrapping: "₹44.25" must never split across lines at large font scales.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        amount,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: text.displaySmall?.copyWith(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: PrilaSpace.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: PrilaSpace.lg,
                      vertical: PrilaSpace.sm + 2,
                    ),
                    decoration: BoxDecoration(
                      // Informational only: neutral surface, so "Rate ride" is the one dark primary on screen.
                      color: paid ? c.pickupGreenSoft : c.bgSecondary,
                      borderRadius: BorderRadius.circular(PrilaRadius.pill),
                      border: paid ? null : Border.all(color: c.borderDefault),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          paid
                              ? LucideIcons.circleCheck
                              : (upi
                                    ? LucideIcons.qrCode
                                    : LucideIcons.banknote),
                          size: 18,
                          color: paid ? c.pickupGreen : c.textSecondary,
                        ),
                        const SizedBox(width: PrilaSpace.sm),
                        Flexible(
                          child: Text(
                            payLine,
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: paid ? c.pickupGreen : c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (discountPaise > 0) ...[
              const SizedBox(height: PrilaSpace.lg),
              // "₹15 covered by Prila": nobody argues about a discounted fare.
              Container(
                padding: const EdgeInsets.all(PrilaSpace.md + 2),
                decoration: BoxDecoration(
                  color: c.pickupGreenSoft,
                  borderRadius: BorderRadius.circular(PrilaRadius.card),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.badgePercent,
                      size: 22,
                      color: c.pickupGreen,
                    ),
                    const SizedBox(width: PrilaSpace.md),
                    Expanded(
                      child: Text(
                        l10n.promoCovered(inrExact(discountPaise)),
                        style: text.titleSmall?.copyWith(color: c.pickupGreen),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (lines.isNotEmpty) ...[
              const SizedBox(height: PrilaSpace.lg),
              Container(
                padding: const EdgeInsets.all(PrilaSpace.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(PrilaRadius.card),
                  border: Border.all(color: c.borderDefault),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.fareBreakdown, style: text.titleSmall),
                    const SizedBox(height: PrilaSpace.sm),
                    for (final l in lines)
                      _Line(
                        label:
                            l.kind == FareLineKind.discount &&
                                code != null &&
                                code.isNotEmpty
                            ? '${fareLineLabel(l10n, l.kind)} · $code'
                            : fareLineLabel(l10n, l.kind),
                        value: l.kind == FareLineKind.discount
                            ? '− ${inr2(l.paise)}'
                            : inr2(l.paise),
                        color: l.kind == FareLineKind.discount
                            ? c.pickupGreen
                            : null,
                      ),
                    Divider(height: 24, color: c.borderDefault),
                    _Line(
                      label: l10n.youPayLabel,
                      value: inr2(totalPaise),
                      strong: true,
                    ),
                  ],
                ),
              ),
            ],
            if (adBanner != null) adBanner!, // sponsored, below the fare breakdown
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.color,
    this.strong = false,
  });
  final String label;
  final String value;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: (strong ? text.titleSmall : text.bodyMedium)?.copyWith(
                color: strong ? c.textPrimary : c.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: (strong ? text.titleMedium : text.bodyMedium)?.copyWith(
              fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
              color: color ?? c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
