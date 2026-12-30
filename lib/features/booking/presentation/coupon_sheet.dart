import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/domain/coupon_messages.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Flat bottom sheet for the Confirm Ride "Apply coupon" row: type a code, or tap an offer.
///
/// [onApply] asks the server (`POST /coupons/validate`) and returns null when the code was accepted
/// (the sheet then closes) or the failure to show under the field. Savings are the server's numbers.
class CouponSheet extends StatefulWidget {
  const CouponSheet({
    super.key,
    required this.offers,
    required this.onApply,
    this.appliedCode,
    this.appliedSaving,
    this.appliedAuto = false,
    this.onRemove,
  });

  final List<CouponOffer> offers;
  final String? appliedCode;

  /// Formatted saving of the applied coupon (server number), e.g. "₹30".
  final String? appliedSaving;
  final bool appliedAuto;
  final Future<Object?> Function(String code) onApply;
  final VoidCallback? onRemove;

  @override
  State<CouponSheet> createState() => _CouponSheetState();
}

class _CouponSheetState extends State<CouponSheet> {
  final _ctrl = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _apply(String raw) async {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty || _busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.onApply(code);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = couponErrorMessage(AppLocalizations.of(context), failure);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.lg,
            0,
            PrilaSpace.lg,
            PrilaSpace.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.couponSheetTitle, style: text.titleLarge),
              const SizedBox(height: PrilaSpace.md),
              if (widget.appliedCode != null && widget.onRemove != null) ...[
                _AppliedRow(
                  summary: widget.appliedAuto
                      ? l10n.couponAppliedAuto(
                          widget.appliedCode!,
                          widget.appliedSaving ?? '',
                        )
                      : l10n.couponAppliedManual(
                          widget.appliedCode!,
                          widget.appliedSaving ?? '',
                        ),
                  onRemove: () {
                    widget.onRemove!();
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(height: PrilaSpace.md),
              ],
              // The error line under the field grows/shrinks the sheet smoothly instead of jumping.
              _SmoothSize(
                child: TextField(
                  key: const ValueKey('coupon-code-field'),
                  autofocus: false,
                  controller: _ctrl,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
                    LengthLimitingTextInputFormatter(24),
                    _UpperCase(),
                  ],
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: _apply,
                  style: text.titleSmall,
                  decoration: InputDecoration(
                    hintText: l10n.couponEnterCode,
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                ),
              ),
              const SizedBox(height: PrilaSpace.md),
              // PrilaButton cross-fades its label and spinner while [_busy] (fixed height, so no jump).
              PrilaButton(
                key: const ValueKey('coupon-apply'),
                label: l10n.apply,
                loading: _busy,
                onPressed: () => _apply(_ctrl.text),
              ),
              const SizedBox(height: PrilaSpace.lg),
              if (widget.offers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: PrilaSpace.md),
                  child: Text(
                    l10n.couponNoOffers,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: c.textMuted),
                  ),
                )
              else
                for (final o in widget.offers) ...[
                  _OfferTile(
                    offer: o,
                    applied: o.code == widget.appliedCode,
                    onTap: _busy ? null : () => _apply(o.code),
                  ),
                  const SizedBox(height: PrilaSpace.sm),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

/// AnimatedSize (220 ms easeOutCubic) for the field + error line; reduce-motion gets the child as is
/// (a zero-duration AnimatedSize re-dirties itself during layout).
class _SmoothSize extends StatelessWidget {
  const _SmoothSize({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (PrilaMotion.reduced(context)) return child;
    return AnimatedSize(
      duration: PrilaMotion.normal,
      curve: PrilaMotion.curve,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

/// Top of the sheet when a coupon is in the fare: "CODE · Auto-applied · Saving ₹30" with a `Remove` action.
class _AppliedRow extends StatelessWidget {
  const _AppliedRow({required this.summary, required this.onRemove});
  final String summary;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Container(
      key: const ValueKey('coupon-applied-row'),
      padding: const EdgeInsets.only(left: PrilaSpace.md + 2),
      decoration: BoxDecoration(
        color: c.pickupGreenSoft,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.pickupGreen),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.badgeCheck, size: 18, color: c.pickupGreen),
          const SizedBox(width: PrilaSpace.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PrilaSpace.sm),
              child: Text(
                summary,
                style: text.labelLarge?.copyWith(
                  color: c.pickupGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: l10n.couponRemove,
            excludeSemantics: true,
            child: PrilaPressable(
              key: const ValueKey('coupon-remove'),
              onTap: onRemove,
              borderRadius: BorderRadius.circular(PrilaRadius.card),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PrilaSpace.md,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      l10n.couponRemoveShort,
                      style: text.labelLarge?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

class _OfferTile extends StatelessWidget {
  const _OfferTile({
    required this.offer,
    required this.applied,
    required this.onTap,
  });
  final CouponOffer offer;
  final bool applied;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final saving = offer.discountPaise;
    final tags = <String>[
      if (!offer.applicable && offer.minFarePaise > 0)
        l10n.couponMinFareTag(inrExact(offer.minFarePaise)),
      if (offer.requiresShakthi) l10n.couponShakthiTag,
    ];
    return Opacity(
      opacity: offer.applicable ? 1 : 0.6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: applied ? c.pickupGreenSoft : c.bgPrimary,
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          border: Border.all(color: applied ? c.pickupGreen : c.borderDefault),
        ),
        child: PrilaPressable(
          onTap: onTap,
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          child: Padding(
            padding: const EdgeInsets.all(PrilaSpace.md + 2),
            child: Row(
              children: [
                Icon(
                  applied ? LucideIcons.circleCheck : LucideIcons.percent,
                  size: 20,
                  color: applied ? c.pickupGreen : c.textPrimary,
                ),
                const SizedBox(width: PrilaSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.code,
                        style: text.titleSmall?.copyWith(letterSpacing: 0.5),
                      ),
                      Text(offer.title, style: text.bodySmall),
                      if (tags.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            tags.join(' · '),
                            style: text.labelSmall?.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (saving != null && offer.applicable) ...[
                  const SizedBox(width: PrilaSpace.md),
                  Text(
                    l10n.couponSave(inrExact(saving)),
                    style: text.labelLarge?.copyWith(
                      color: c.pickupGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
