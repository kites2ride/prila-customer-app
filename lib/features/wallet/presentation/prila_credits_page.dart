import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/l10n/app_localizations.dart';

enum CreditFilter { all, earned, used }

/// Prila Credits: balance and ledger history (All / Earned / Used).
/// Flat 1dp-bordered surfaces only; the ledger comes from `GET /rider/wallet` and is empty until the server sends it.
class PrilaCreditsPage extends ConsumerStatefulWidget {
  const PrilaCreditsPage({super.key});

  @override
  ConsumerState<PrilaCreditsPage> createState() => _PrilaCreditsPageState();
}

class _PrilaCreditsPageState extends ConsumerState<PrilaCreditsPage> {
  var _filter = CreditFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summaryAsync = ref.watch(walletSummaryProvider);
    final s = summaryAsync.valueOrNull ?? WalletSummary.empty;
    final loading = summaryAsync.isLoading && !summaryAsync.hasValue;
    final lang = Localizations.localeOf(context).languageCode;
    final all = s.credits;
    final shown = switch (_filter) {
      CreditFilter.all => all,
      CreditFilter.earned => all.where((e) => e.isEarned).toList(),
      CreditFilter.used => all.where((e) => !e.isEarned).toList(),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.prilaCredits)),
      body: SafeArea(
        child: RefreshIndicator(
          color: Theme.of(context).colorScheme.primary,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(PrilaSpace.lg),
            children: [
              PrilaMaxWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BalanceCard(
                      balance: loading ? null : inrExact(s.creditsPaise),
                      expiry: s.creditExpiry == null
                          ? null
                          : l10n.creditsExpiresOn(
                              inrExact(s.creditExpiry!.paise),
                              _fmt('d MMM', s.creditExpiry!.date, lang),
                            ),
                    ),
                    const SizedBox(height: PrilaSpace.xl),
                    Text(
                      l10n.creditsActivity,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: PrilaSpace.md),
                    // One horizontal row; scrolls instead of overflowing with long (Telugu) labels / large text.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        key: const ValueKey('credits-filters'),
                        children: [
                          for (final f in CreditFilter.values) ...[
                            _FilterChip(
                              label: switch (f) {
                                CreditFilter.all => l10n.creditsFilterAll,
                                CreditFilter.earned => l10n.creditsFilterEarned,
                                CreditFilter.used => l10n.creditsFilterUsed,
                              },
                              selected: _filter == f,
                              onTap: () => setState(() => _filter = f),
                            ),
                            if (f != CreditFilter.values.last)
                              const SizedBox(width: PrilaSpace.sm),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: PrilaSpace.md),
                    if (all.isEmpty)
                      _EmptyState(
                        onCoupons: () => context.push('/coupons'),
                        onRefer: () => context.push('/referrals'),
                      )
                    else if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: PrilaSpace.xxl,
                        ),
                        child: Text(
                          l10n.creditsFilterEmpty,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    else
                      for (final e in shown) _EntryTile(entry: e, lang: lang),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(walletSummaryProvider);
      await ref.read(walletSummaryProvider.future);
    } catch (_) {}
  }

  static String _fmt(String pattern, DateTime d, String lang) {
    try {
      return DateFormat(pattern, lang).format(d);
    } catch (_) {
      return DateFormat(pattern).format(d);
    }
  }
}

/// Flat surface: theme card colour + 1dp border, no shadow, no gradient.
class _Boxed extends StatelessWidget {
  const _Boxed({
    required this.child,
    this.padding = const EdgeInsets.all(PrilaSpace.md + 2),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderNav, width: 1),
      ),
      child: child,
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, this.expiry});
  final String? balance; // null while loading: never flash a fake ₹0
  final String? expiry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return _Boxed(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.creditsAvailable,
            style: text.labelMedium?.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: PrilaSpace.sm),
          SizedBox(
            height: 40,
            child: balance == null
                ? Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      key: const ValueKey('credits-balance-loading'),
                      width: 110,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c.bgSecondary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )
                : Text(
                    balance!,
                    key: const ValueKey('credits-balance'),
                    style: text.headlineMedium?.copyWith(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
          if (expiry != null) ...[
            const SizedBox(height: PrilaSpace.md),
            Container(
              key: const ValueKey('credits-expiry'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(PrilaRadius.chip),
                border: Border.all(color: c.borderNav, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.clock, size: 14, color: c.textMuted),
                  const SizedBox(width: 6),
                  Flexible(child: Text(expiry!, style: text.labelMedium)),
                ],
              ),
            ),
          ],
          const SizedBox(height: PrilaSpace.md),
          Divider(height: 1, thickness: 1, color: c.borderNav),
          const SizedBox(height: PrilaSpace.md),
          Text(
            l10n.creditsNote,
            key: const ValueKey('credits-note'),
            style: text.bodySmall?.copyWith(color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Compact 36dp filter chip. Selected: solid primary; unselected: card fill + 1dp divider border.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.prilaColors;
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? scheme.primary : theme.cardColor,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? scheme.primary : c.borderNav,
            width: 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36, minWidth: 56),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? scheme.onPrimary : c.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.lang});
  final CreditEntry entry;
  final String lang;

  String _title(AppLocalizations l10n) {
    if (entry.title.isNotEmpty) return entry.title;
    return switch (entry.kind) {
      CreditKind.referral => l10n.creditsKindReferral,
      CreditKind.cashback => l10n.creditsKindCashback,
      CreditKind.rideDiscount => l10n.creditsKindRideDiscount,
      CreditKind.other =>
        entry.isEarned ? l10n.creditsKindEarned : l10n.creditsKindUsed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final earned = entry.isEarned;
    final amount = '${earned ? '+' : '-'}${inrExact(entry.paise.abs())}';
    final when = _PrilaCreditsPageState._fmt('d MMM, h:mm a', entry.at, lang);
    return Padding(
      padding: const EdgeInsets.only(bottom: PrilaSpace.sm),
      child: _Boxed(
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: earned ? c.pickupGreenSoft : c.bgSecondary,
              ),
              child: Icon(
                earned ? LucideIcons.arrowDownLeft : LucideIcons.arrowUpRight,
                size: 20,
                color: earned ? c.pickupGreen : c.textSecondary,
              ),
            ),
            const SizedBox(width: PrilaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title(l10n),
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    entry.reference.isEmpty
                        ? when
                        : '$when · ${entry.reference}',
                    style: text.bodySmall?.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: PrilaSpace.sm),
            Text(
              amount,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: earned ? c.pickupGreen : c.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCoupons, required this.onRefer});
  final VoidCallback onCoupons;
  final VoidCallback onRefer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PrilaSpace.xl),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.borderNav, width: 1),
            ),
            child: Icon(LucideIcons.wallet, size: 22, color: c.textSecondary),
          ),
          const SizedBox(height: PrilaSpace.md),
          Text(
            l10n.creditsEmptyTitle,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: PrilaSpace.xs),
          Text(
            l10n.creditsEmptySub,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: c.textMuted),
          ),
          const SizedBox(height: PrilaSpace.lg),
          PrilaButton(
            label: l10n.creditsViewCoupons,
            minHeight: 48,
            onPressed: onCoupons,
          ),
          const SizedBox(height: PrilaSpace.sm),
          PrilaButton(
            label: l10n.referEarnTitle,
            kind: PrilaButtonKind.secondary,
            minHeight: 48,
            onPressed: onRefer,
          ),
        ],
      ),
    );
  }
}
