import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/referrals/application/referral_apply_state.dart';
import 'package:customer/features/referrals/data/referral_repository.dart';
import 'package:customer/features/referrals/presentation/referral_code_entry.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Shared bottom sheets for Wallet and Account. All are plain white sheets (theme handles the
/// 24px corners and drag handle) and keyboard-safe.

Future<void> _sheet(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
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
        final code = normalizeReferralCode(raw);
        if (code.isEmpty) {
          _snack(ctx, l10n.codeInvalid);
          return false;
        }
        try {
          await ref.read(referralRepositoryProvider).apply(code);
          markReferralApplied(ref, code);
          _snack(ctx, l10n.referralApplied);
          return true;
        } on AppFailure catch (e) {
          final r = referralRejectionFromCode(e.code);
          if (r == ReferralRejection.alreadyReferred || r == ReferralRejection.alreadyOnboarded) {
            // The server says this rider can no longer add a code: stop offering it.
            markReferralLocked(ref);
          }
          _snack(ctx, r == null ? l10n.codeInvalid : referralErrorText(l10n, e));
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
