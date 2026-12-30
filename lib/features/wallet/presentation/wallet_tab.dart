import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/referrals/application/referral_apply_state.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_sheets.dart';
import 'package:customer/features/wallet/coupons_page.dart' show openCouponCodeEntry;
import 'package:customer/l10n/app_localizations.dart';

/// Wallet tab: Prila Credits, how the rider pays, coupons & referrals.
/// Credits and promos come from the server (empty / ₹0.00 when there is nothing yet).
class WalletTab extends ConsumerWidget {
  const WalletTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summaryAsync = ref.watch(walletSummaryProvider);
    final summary = summaryAsync.valueOrNull ?? WalletSummary.empty;
    final loadingBalance = summaryAsync.isLoading && !summaryAsync.hasValue;
    final pref = ref.watch(paymentPrefProvider);
    // Coupons master switch: off = no Coupons / Add coupon code rows at all.
    final couponsOn = ref.watch(couponsEnabledProvider);
    final canApplyReferral = ref.watch(walletReferralApplyProvider).canApply;
    final offers = couponsOn ? (ref.watch(availableCouponsProvider).valueOrNull ?? const []) : const <CouponOffer>[];
    final offerCount = offers.length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          PrilaSpace.lg,
          PrilaSpace.lg,
          PrilaSpace.lg,
          // Floating capsule nav = 66 + 14 margin (+ system inset): keep ~30px clear above it.
          context.navBottomSpace +
              (context.isExpanded ? 0 : MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          PrilaMaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.wallet, style: text.headlineMedium),
                const SizedBox(height: PrilaSpace.lg),
                _CreditsCard(
                  label: l10n.prilaCredits,
                  hint: summary.creditsPaise == 0 ? l10n.creditsHintNoBalance : l10n.creditsHint,
                  historyLabel: l10n.creditsHistoryLink,
                  creditsPaise: summary.creditsPaise,
                  loading: loadingBalance,
                  onTap: () => context.push('/credits'),
                ).prilaEnter(context),
                const SizedBox(height: PrilaSpace.xl),
                if (offerCount > 0) ...[
                  _CouponBanner(
                    key: const ValueKey('wallet-coupon-banner'),
                    text: l10n.couponReadyBanner(offers.first.title),
                    onTap: () => context.push('/coupons'),
                  ),
                  const SizedBox(height: PrilaSpace.xl),
                ],
                _SectionTitle(l10n.paymentMethods),
                _Group(
                  children: [
                    _WalletRow(
                      tint: 'violet',
                      icon: LucideIcons.qrCode,
                      title: l10n.upiScanPay,
                      subtitle: l10n.upiScanPayHint,
                      trailing: _Radio(
                        selected: pref == PaymentPref.upi,
                        defaultLabel: l10n.walletDefault,
                      ),
                      onTap: () => ref
                          .read(paymentPrefProvider.notifier)
                          .set(PaymentPref.upi),
                    ),
                    _WalletRow(
                      tint: 'green',
                      icon: LucideIcons.banknote,
                      title: l10n.cash,
                      subtitle: l10n.cashHint,
                      trailing: _Radio(
                        selected: pref == PaymentPref.cash,
                        defaultLabel: l10n.walletDefault,
                      ),
                      onTap: () => ref
                          .read(paymentPrefProvider.notifier)
                          .set(PaymentPref.cash),
                    ),
                  ],
                ),
                const SizedBox(height: PrilaSpace.xl),
                _SectionTitle(l10n.couponsReferrals),
                _Group(
                  children: [
                    if (couponsOn) ...[
                    _WalletRow(
                      tint: 'pink',
                      icon: LucideIcons.tag,
                      title: l10n.coupons,
                      subtitle: l10n.couponsSub,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (offerCount > 0) _CountPill(label: l10n.couponsActiveBadge(offerCount)),
                          const SizedBox(width: 4),
                          const _Chevron(),
                        ],
                      ),
                      onTap: () => context.push('/coupons'),
                    ),
                    _WalletRow(
                      key: const ValueKey('wallet-add-coupon-code'),
                      tint: 'slate',
                      icon: LucideIcons.plus,
                      title: l10n.addCouponCode,
                      subtitle: l10n.addCouponSub,
                      trailing: const _Chevron(),
                      onTap: () => openCouponCodeEntry(context, ref),
                    ),
                    ],
                    if (canApplyReferral)
                    _WalletRow(
                      key: const ValueKey('wallet-add-referral'),
                      tint: 'sky',
                      icon: LucideIcons.userPlus,
                      title: l10n.addReferralCode,
                      subtitle: l10n.referralHint,
                      trailing: const _Chevron(),
                      onTap: () => showReferralInputSheet(context, ref),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Obsidian card: muted label + chevron (credit history), big tabular balance, info chip.
class _CreditsCard extends StatelessWidget {
  const _CreditsCard({
    required this.label,
    required this.hint,
    required this.historyLabel,
    required this.creditsPaise,
    required this.onTap,
    this.loading = false,
  });
  final String label;
  final String hint;
  final String historyLabel;
  final int creditsPaise;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final amount = inrExact(
      creditsPaise,
    ); // whole rupees without .00; paise only when non-zero
    return Material(
      color: c.obsidian,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: text.labelMedium?.copyWith(
                        fontSize: 13,
                        color: c.onObsidianMuted,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
                    decoration: BoxDecoration(
                      color: c.obsidianChip,
                      borderRadius: BorderRadius.circular(PrilaRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          historyLabel,
                          style: text.labelMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.onObsidian,
                          ),
                        ),
                        Icon(
                          LucideIcons.chevronRight,
                          size: 16,
                          color: c.onObsidian,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PrilaSpace.sm),
              // Never show a fake ₹0.00 while the real balance is still loading.
              if (loading)
                SizedBox(
                  height: 40,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _BalancePulse(color: c.obsidianChip),
                  ),
                )
              else
                Text(
                  amount,
                  style: text.headlineMedium?.copyWith(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: c.onObsidian,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              const SizedBox(height: PrilaSpace.lg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: c.obsidianChip,
                  borderRadius: BorderRadius.circular(PrilaRadius.pill),
                ),
                // One line: scales down a touch rather than wrapping ("Auto-" / "applies").
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    hint,
                    maxLines: 1,
                    softWrap: false,
                    style: text.labelSmall?.copyWith(
                      fontSize: 11.5,
                      color: c.onObsidianSoft,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flat pulsing block for the balance (flutter_animate fade, no gradient; static under reduce-motion).
class _BalancePulse extends StatelessWidget {
  const _BalancePulse({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    final block = Container(
      width: 120,
      height: 30,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    if (PrilaMotion.reduced(context)) return block;
    return block
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .fade(
          begin: 0.45,
          end: 1,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// White grouped card (16px radius, 1px border) with soft inset dividers between rows.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderNav),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 66,
                endIndent: 16,
                color: c.dividerSoft,
              ),
            children[i],
          ],
        ],
      ),
    ).prilaEnter(context, index: 1);
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({
    super.key,
    required this.tint,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });
  final String tint;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final t = c.serviceTint(tint);
    return Semantics(
      button: true,
      label: title,
      child: PrilaPressable(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PrilaSpace.lg,
              vertical: PrilaSpace.md,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: t.fill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: t.icon),
                ),
                const SizedBox(width: PrilaSpace.md + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: text.bodySmall),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: PrilaSpace.sm),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Selected = solid brand circle + white check, with a small "Default" pill; unselected = hollow ring.
class _Radio extends StatelessWidget {
  const _Radio({required this.selected, required this.defaultLabel});
  final bool selected;
  final String defaultLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (selected) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: c.brandAccentSoft,
              borderRadius: BorderRadius.circular(PrilaRadius.pill),
            ),
            child: Text(
              defaultLabel,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(fontWeight: FontWeight.w700, color: c.brandAccent),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? c.brandAccent : Colors.transparent,
            border: selected
                ? null
                : Border.all(color: c.borderStrong, width: 1.5),
          ),
          child: selected
              ? Icon(LucideIcons.check, size: 14, color: c.textOnAccent)
              : null,
        ),
      ],
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Icon(
    LucideIcons.chevronRight,
    size: 18,
    color: context.prilaColors.textMuted,
  );
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: c.brandAccentSoft,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(fontWeight: FontWeight.w700, color: c.brandAccent),
      ),
    );
  }
}

/// Flat 1dp-bordered highlight for the rider's top active coupon (e.g. an earned referral reward).
class _CouponBanner extends StatelessWidget {
  const _CouponBanner({super.key, required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Semantics(
      button: true,
      label: text,
      child: PrilaPressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
          decoration: BoxDecoration(
            color: c.brandAccentSoft,
            borderRadius: BorderRadius.circular(PrilaRadius.card),
            border: Border.all(color: c.brandAccent),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.ticket, size: 20, color: c.brandAccent),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: c.brandAccent),
                ),
              ),
              const _Chevron(),
            ],
          ),
        ),
      ),
    );
  }
}
