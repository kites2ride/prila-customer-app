import 'package:flutter/material.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Shared bottom sheets for Wallet and Account. All are plain white sheets (theme handles the
/// 24px corners and drag handle) and keyboard-safe.

Future<void> _sheet(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.xl),
          child: builder(ctx),
        ),
      ),
    );

void _snack(BuildContext context, String msg) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

/// Saves a promo code for the next booking. The estimate call validates it server-side.
/// Returns true when the code was accepted locally (valid shape and coupons are on).
bool applyPromoCode(BuildContext context, WidgetRef ref, String raw) {
  final l10n = AppLocalizations.of(context);
  final code = PromoOffer.normalizeCode(raw);
  if (ref.read(bootstrapProvider).valueOrNull?.flags['coupons'] != true) {
    _snack(context, l10n.promoNotAvailable);
    return false;
  }
  if (code == null) {
    _snack(context, l10n.codeInvalid);
    return false;
  }
  ref.read(pendingCouponProvider.notifier).state = code;
  _snack(context, l10n.promoSaved);
  return true;
}

/// "Promotions": the codes the server currently offers, each with a 1-tap Apply.
Future<void> showPromosSheet(BuildContext context, WidgetRef ref) {
  return _sheet(context, (ctx) => _PromosBody(ref: ref));
}

class _PromosBody extends ConsumerWidget {
  const _PromosBody({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final promos = ref.watch(walletSummaryProvider).valueOrNull?.promos ?? const <PromoOffer>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.promotions, style: text.titleLarge),
        const SizedBox(height: PrilaSpace.lg),
        if (promos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: PrilaSpace.xl),
            child: Text(l10n.noPromos, textAlign: TextAlign.center, style: text.bodyMedium),
          )
        else
          for (final p in promos) ...[
            Container(
              padding: const EdgeInsets.all(PrilaSpace.md + 2),
              decoration: BoxDecoration(
                color: c.bgPrimary,
                borderRadius: BorderRadius.circular(PrilaRadius.card),
                border: Border.all(color: c.borderNav),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: text.titleSmall),
                        if (p.description.isNotEmpty) Text(p.description, style: text.bodySmall),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: c.brandAccentSoft, borderRadius: BorderRadius.circular(PrilaRadius.chip)),
                          child: Text(p.code, style: text.labelSmall?.copyWith(color: c.brandAccent, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: PrilaSpace.md),
                  TextButton(
                    onPressed: () {
                      if (applyPromoCode(context, ref, p.code)) Navigator.of(context).pop();
                    },
                    child: Text(l10n.apply),
                  ),
                ],
              ),
            ),
            const SizedBox(height: PrilaSpace.sm + 2),
          ],
      ],
    );
  }
}

/// "Add promo code": uppercase input + solid dark CTA.
Future<void> showAddPromoSheet(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  return _sheet(
    context,
    (ctx) => _CodeSheet(
      title: l10n.addPromoCode,
      hint: l10n.promoInputHint,
      cta: l10n.applyCode,
      onSubmit: (code) async => applyPromoCode(ctx, ref, code),
    ),
  );
}

/// "Add referral code": submits an invite code a friend gave the rider.
Future<void> showReferralInputSheet(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  return _sheet(
    context,
    (ctx) => _CodeSheet(
      title: l10n.addReferralCode,
      hint: l10n.referralInputHint,
      cta: l10n.applyCode,
      onSubmit: (raw) async {
        if (ref.read(bootstrapProvider).valueOrNull?.flags['referrals'] != true) {
          _snack(ctx, l10n.referralNotAvailable);
          return false;
        }
        final code = PromoOffer.normalizeCode(raw);
        if (code == null) {
          _snack(ctx, l10n.codeInvalid);
          return false;
        }
        try {
          await ref.read(walletRepositoryProvider).applyReferral(code);
          ref.invalidate(walletSummaryProvider);
          _snack(ctx, l10n.referralApplied);
          return true;
        } on AppFailure {
          _snack(ctx, l10n.codeInvalid);
          return false;
        }
      },
    ),
  );
}

class _CodeSheet extends StatefulWidget {
  const _CodeSheet({required this.title, required this.hint, required this.cta, required this.onSubmit});
  final String title;
  final String hint;
  final String cta;

  /// Returns true to close the sheet.
  final Future<bool> Function(String code) onSubmit;

  @override
  State<_CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends State<_CodeSheet> {
  final _ctrl = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _ctrl.text.trim().isEmpty) return;
    setState(() => _busy = true);
    final close = await widget.onSubmit(_ctrl.text);
    if (!mounted) return;
    if (close) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: PrilaSpace.lg),
        TextField(
          controller: _ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          textInputAction: TextInputAction.done,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')), LengthLimitingTextInputFormatter(20)],
          onSubmitted: (_) => _submit(),
          style: Theme.of(context).textTheme.titleSmall,
          decoration: InputDecoration(hintText: widget.hint),
        ),
        const SizedBox(height: PrilaSpace.lg),
        PrilaButton(label: widget.cta, onPressed: _submit, loading: _busy),
      ],
    );
  }
}

/// "Refer & Earn": the rider's own code to copy, and a WhatsApp share.
Future<void> showInviteSheet(BuildContext context, WidgetRef ref) {
  return _sheet(context, (ctx) => const _InviteBody());
}

class _InviteBody extends ConsumerWidget {
  const _InviteBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final summary = ref.watch(walletSummaryProvider).valueOrNull ?? WalletSummary.empty;
    final code = summary.referralCode;

    Future<void> whatsApp() async {
      final msg = Uri.encodeComponent(l10n.inviteShareText(code ?? ''));
      await launchUrl(Uri.parse('https://wa.me/?text=$msg'), mode: LaunchMode.externalApplication);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.referEarnTitle, style: text.titleLarge),
        const SizedBox(height: PrilaSpace.xs),
        Text(
          summary.referralRewardPaise != null
              ? l10n.inviteFriendsSub(rupeesExact(summary.referralRewardPaise))
              : l10n.inviteFriendsSubGeneric,
          style: text.bodyMedium,
        ),
        const SizedBox(height: PrilaSpace.lg),
        if (code == null)
          Container(
            padding: const EdgeInsets.all(PrilaSpace.lg),
            decoration: BoxDecoration(color: c.bgSecondary, borderRadius: BorderRadius.circular(PrilaRadius.card)),
            child: Text(l10n.referralSoon, textAlign: TextAlign.center, style: text.bodyMedium),
          )
        else ...[
          Text(l10n.yourReferralCode, style: text.bodySmall),
          const SizedBox(height: PrilaSpace.sm),
          Container(
            padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.sm, PrilaSpace.sm),
            decoration: BoxDecoration(
              color: c.brandAccentSoft,
              borderRadius: BorderRadius.circular(PrilaRadius.card),
              border: Border.all(color: c.borderNav),
            ),
            child: Row(
              children: [
                Expanded(child: Text(code, style: text.titleLarge?.copyWith(letterSpacing: 2, color: c.brandAccent))),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    _snack(context, l10n.codeCopied);
                  },
                  icon: const Icon(LucideIcons.copy, size: 16),
                  label: Text(l10n.copyCode),
                ),
              ],
            ),
          ),
          const SizedBox(height: PrilaSpace.lg),
          // Solid green share button (WhatsApp).
          Material(
            color: c.pickupGreen,
            borderRadius: BorderRadius.circular(PrilaRadius.button),
            child: InkWell(
              borderRadius: BorderRadius.circular(PrilaRadius.button),
              onTap: whatsApp,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.messageCircle, size: 20, color: c.onObsidian),
                      const SizedBox(width: PrilaSpace.sm),
                      Text(l10n.shareWhatsApp, style: text.labelLarge?.copyWith(color: c.onObsidian)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Credit history sheet (no ledger endpoint yet: shows an honest empty state).
Future<void> showCreditHistorySheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return _sheet(
    context,
    (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.prilaCredits, style: Theme.of(ctx).textTheme.titleLarge),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: PrilaSpace.xxl),
          child: Text(l10n.creditHistoryEmpty, textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
