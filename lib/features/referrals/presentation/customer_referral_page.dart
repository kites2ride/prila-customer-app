import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/prila_card.dart';
import 'package:customer/core/widgets/stat_tile.dart';
import 'package:customer/features/referrals/application/referral_apply_state.dart';
import 'package:customer/features/referrals/data/referral_repository.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Opens an external URL (the WhatsApp share link). Returns false when nothing could handle it.
/// Overridable so tests never leave the app.
typedef ReferralShareLauncher = Future<bool> Function(Uri uri);

final referralShareLauncherProvider = Provider<ReferralShareLauncher>(
  (ref) => (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

/// Account -> Refer & Earn. Fetches the overview on open (the server auto-creates the code) and shows
/// the code card (Copy / Share via WhatsApp), Invited and Rewards Earned cards, and friends' progress.
class CustomerReferralPage extends ConsumerStatefulWidget {
  const CustomerReferralPage({super.key});

  @override
  ConsumerState<CustomerReferralPage> createState() => _CustomerReferralPageState();
}

class _CustomerReferralPageState extends ConsumerState<CustomerReferralPage> {
  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _copy(String code) async {
    final done = AppLocalizations.of(context).codeCopied;
    await Clipboard.setData(ClipboardData(text: code));
    _snack(done);
  }

  Future<void> _share(ReferralOverview o) async {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final code = o.code ?? '';
    // The server's message already holds the code and the download link; used verbatim.
    final message = o.shareMessage(lang) ?? l10n.inviteShareText(code);
    var opened = false;
    try {
      opened = await ref.read(referralShareLauncherProvider)(
        Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}'),
      );
    } catch (_) {
      opened = false;
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: message));
    _snack(l10n.referralShareCopied);
  }

  Future<void> _refresh() async {
    ref.invalidate(referralOverviewProvider);
    try {
      await ref.read(referralOverviewProvider.future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final async = ref.watch(referralOverviewProvider);
    final overview = async.valueOrNull;
    final config = ref.watch(referralConfigProvider).valueOrNull;

    final Widget body;
    // The server always returns a code (auto-generated on first fetch); a missing code is treated as a failed load.
    if (config != null && !config.enabled) {
      body = const _ProgramOnBreak();
    } else if (overview == null || !overview.hasCode) {
      body = (async.hasError || overview != null)
          ? _LoadError(onRetry: _refresh)
          : const _Loading();
    } else {
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: PrilaMaxWidth(
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.lg, PrilaSpace.xxl),
            children: _withCode(context, overview, config),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.bgScreen,
      appBar: AppBar(
        backgroundColor: c.bgScreen,
        leading: IconButton(
          key: const ValueKey('referral-close'),
          tooltip: l10n.close,
          icon: const Icon(LucideIcons.x),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: Text(l10n.referEarnTitle),
      ),
      body: SafeArea(child: body),
    );
  }

  List<Widget> _withCode(BuildContext context, ReferralOverview o, ReferralConfig? config) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final code = o.code!;
    final referredBy = o.apply.referredByCode ?? ref.watch(appliedReferralCodeProvider)?.referredByCode;
    return [
      if (config == null)
        const SkeletonBox(key: ValueKey('referral-explain-loading'), height: 60, radius: 8)
      else
        Text(
          l10n.referralExplain(config.riderRequiredTrips, config.riderRewardAmountText),
          key: const ValueKey('referral-explain'),
          style: text.bodyMedium?.copyWith(color: c.textSecondary),
        ),
      const SizedBox(height: PrilaSpace.lg),
      if (referredBy != null) ...[
        Container(
          key: const ValueKey('referral-referred-badge'),
          padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.md, vertical: PrilaSpace.sm),
          decoration: BoxDecoration(
            color: c.bgSecondary,
            borderRadius: BorderRadius.circular(PrilaRadius.input),
            border: Border.all(color: c.borderDefault),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.badgeCheck, size: 18, color: c.textSecondary),
              const SizedBox(width: PrilaSpace.sm),
              Expanded(child: Text(l10n.referredWithCode(referredBy), style: text.bodySmall?.copyWith(color: c.textSecondary, fontWeight: FontWeight.w600))),
            ],
          ),
        ),
        const SizedBox(height: PrilaSpace.lg),
      ],
      PrilaCard(
        key: const ValueKey('referral-code-card'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.yourReferralCode, style: text.labelMedium?.copyWith(color: c.textMuted)),
            const SizedBox(height: PrilaSpace.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                code,
                key: const ValueKey('referral-code'),
                style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 3),
              ),
            ),
            const SizedBox(height: PrilaSpace.lg),
            PrilaButton(
              key: const ValueKey('referral-copy'),
              label: l10n.referralCopyCode,
              icon: LucideIcons.copy,
              kind: PrilaButtonKind.secondary,
              onPressed: () => _copy(code),
            ),
            const SizedBox(height: PrilaSpace.sm),
            PrilaButton(
              key: const ValueKey('referral-share'),
              label: l10n.referralShare,
              icon: LucideIcons.messageCircle,
              onPressed: () => _share(o),
            ),
          ],
        ),
      ),
      const SizedBox(height: PrilaSpace.lg),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: StatTile(key: const ValueKey('referral-stat-invited'), label: l10n.referralInvited, value: '${o.stats.totalInvited}')),
            const SizedBox(width: PrilaSpace.md),
            Expanded(
              child: StatTile(
                key: const ValueKey('referral-stat-earned'),
                label: l10n.referralRewardsEarned,
                value: inrExact(o.stats.totalEarnedPaise),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: PrilaSpace.xl),
      Text(l10n.referralFriendsTitle, style: text.titleSmall),
      const SizedBox(height: PrilaSpace.sm),
      if (o.referrals.isEmpty)
        Padding(
          key: const ValueKey('referral-empty'),
          padding: const EdgeInsets.symmetric(vertical: PrilaSpace.xl),
          child: Text(l10n.referralNoInvites, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: c.textSecondary)),
        )
      else
        for (final r in o.referrals)
          Padding(
            padding: const EdgeInsets.only(bottom: PrilaSpace.sm),
            child: _FriendRow(entry: r),
          ),
    ];
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({required this.entry});
  final ReferralEntry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final status = switch (entry.status) {
      ReferralStatus.pending => l10n.referralStatusPending,
      ReferralStatus.qualified => l10n.referralStatusQualified,
      ReferralStatus.credited => l10n.referralStatusCredited,
      ReferralStatus.rejected => l10n.referralStatusRejected,
    };
    return PrilaCard(
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name ?? l10n.referralFriendDefault, style: text.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(status, style: text.bodySmall?.copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          if (entry.requiredTrips > 0) ...[
            const SizedBox(width: PrilaSpace.md),
            Text(l10n.referralProgress(entry.completedTrips, entry.requiredTrips), style: text.labelLarge),
          ],
        ],
      ),
    );
  }
}

/// Flat notice shown when ops switch the referral programme off: text only, no illustration.
class _ProgramOnBreak extends StatelessWidget {
  const _ProgramOnBreak();

  @override
  Widget build(BuildContext context) => Center(
        key: const ValueKey('referral-disabled'),
        child: Padding(
          padding: const EdgeInsets.all(PrilaSpace.xxxl),
          child: Text(
            AppLocalizations.of(context).referralProgramBreak,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.prilaColors.textSecondary),
          ),
        ),
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    return Center(
      key: const ValueKey('referral-error'),
      child: Padding(
        padding: const EdgeInsets.all(PrilaSpace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.wifiOff, size: 36, color: c.dropRed),
            const SizedBox(height: PrilaSpace.md),
            Text(l10n.referralLoadError, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: PrilaSpace.lg),
            PrilaButton(key: const ValueKey('referral-retry'), label: l10n.referralRetry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
        key: ValueKey('referral-loading'),
        padding: EdgeInsets.all(PrilaSpace.lg),
        child: Column(
          children: [
            SkeletonBox(height: 120, radius: 16),
            SizedBox(height: PrilaSpace.lg),
            SkeletonBox(height: 72, radius: 16),
          ],
        ),
      );
}
