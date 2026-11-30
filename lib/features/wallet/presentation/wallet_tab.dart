import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_sheets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Wallet tab: Prila Credits, how the rider pays, promotions & referrals.
/// Credits and promos come from the server (empty / ₹0.00 when there is nothing yet).
class WalletTab extends ConsumerWidget {
  const WalletTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final summary = ref.watch(walletSummaryProvider).valueOrNull ?? WalletSummary.empty;
    final pref = ref.watch(paymentPrefProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.lg, PrilaSpace.lg, context.navBottomSpace),
        children: [
          PrilaMaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.wallet, style: text.headlineMedium),
                const SizedBox(height: PrilaSpace.lg),
                _CreditsCard(
                  label: l10n.prilaCredits,
                  hint: l10n.creditsHint,
                  creditsPaise: summary.creditsPaise,
                  onTap: () => showCreditHistorySheet(context),
                ),
                const SizedBox(height: PrilaSpace.xl),
                _SectionTitle(l10n.paymentMethods),
                _Group(
                  children: [
                    _WalletRow(
                      tint: 'violet',
                      icon: LucideIcons.qrCode,
                      title: l10n.upiScanPay,
                      subtitle: l10n.upiScanPayHint,
                      trailing: _Radio(selected: pref == PaymentPref.upi),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(paymentPrefProvider.notifier).set(PaymentPref.upi);
                      },
                    ),
                    _WalletRow(
                      tint: 'green',
                      icon: LucideIcons.banknote,
                      title: l10n.cash,
                      subtitle: l10n.cashHint,
                      trailing: _Radio(selected: pref == PaymentPref.cash),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(paymentPrefProvider.notifier).set(PaymentPref.cash);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: PrilaSpace.xl),
                _SectionTitle(l10n.promotionsReferrals),
                _Group(
                  children: [
                    _WalletRow(
                      tint: 'pink',
                      icon: LucideIcons.tag,
                      title: l10n.promotions,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (summary.promos.isNotEmpty) _CountPill(count: summary.promos.length),
                          const SizedBox(width: 4),
                          const _Chevron(),
                        ],
                      ),
                      onTap: () => showPromosSheet(context, ref),
                    ),
                    _WalletRow(
                      tint: 'slate',
                      icon: LucideIcons.plus,
                      title: l10n.addPromoCode,
                      trailing: const _Chevron(),
                      onTap: () => showAddPromoSheet(context, ref),
                    ),
                    _WalletRow(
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
  const _CreditsCard({required this.label, required this.hint, required this.creditsPaise, required this.onTap});
  final String label;
  final String hint;
  final int creditsPaise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final amount = '₹${(creditsPaise / 100).toStringAsFixed(2)}'; // exact paise, always two decimals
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
                  Expanded(child: Text(label, style: text.labelMedium?.copyWith(fontSize: 13, color: c.onObsidianMuted))),
                  Icon(LucideIcons.chevronRight, size: 20, color: c.onObsidian),
                ],
              ),
              const SizedBox(height: PrilaSpace.sm),
              Text(amount, style: text.headlineMedium?.copyWith(fontSize: 32, fontWeight: FontWeight.w700, color: c.onObsidian)),
              const SizedBox(height: PrilaSpace.lg),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: c.obsidianChip, borderRadius: BorderRadius.circular(PrilaRadius.pill)),
                child: Text(hint, style: text.labelSmall?.copyWith(fontSize: 11.5, color: c.onObsidianSoft)),
              ),
            ],
          ),
        ),
      ),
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
            if (i > 0) Divider(height: 1, indent: 66, endIndent: 16, color: c.dividerSoft),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _WalletRow extends StatelessWidget {
  const _WalletRow({required this.tint, required this.icon, required this.title, this.subtitle, this.trailing, required this.onTap});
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
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: t.fill, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 20, color: t.icon),
                ),
                const SizedBox(width: PrilaSpace.md + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      if (subtitle != null) Text(subtitle!, style: text.bodySmall),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: PrilaSpace.sm), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Icon(selected ? LucideIcons.circleCheck : LucideIcons.circle, size: 22, color: selected ? c.brandAccent : c.borderStrong);
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Icon(LucideIcons.chevronRight, size: 18, color: context.prilaColors.textMuted);
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c.brandAccentSoft, borderRadius: BorderRadius.circular(PrilaRadius.pill)),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: c.brandAccent),
      ),
    );
  }
}
