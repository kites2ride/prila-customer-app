import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/domain/account_deleted_info.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Subject support filters on: kept in English on purpose (not localized).
const kAccountRestoreEmailSubject = 'Prila Account Restore Request';

/// The `mailto:` link for a restore request. [phone] (when known) goes in the body so support can
/// find the account; the rider can edit it before sending.
Uri accountRestoreMailto(String email, {String? body}) =>
    Uri(scheme: 'mailto', path: email, query: _encodeQuery({'subject': kAccountRestoreEmailSubject, 'body': ?body}));

// `Uri(queryParameters:)` encodes spaces as `+`, which mail apps show literally; use %20.
String _encodeQuery(Map<String, String> params) =>
    params.entries.map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}').join('&');

/// Non-dismissible popup shown after a successful deletion and when a deleted account tries to log in.
/// Two variants: restore still possible (Email support + Done) or permanently deleted (OK).
/// Flat, 1dp-bordered surface from the app's dialog theme; no gradients.
/// Motion: the shared dialog motion (lib/core/ui/app_transitions.dart): 180 ms fade + 0.96 → 1 scale; none with
/// reduce-motion.
Future<void> showAccountDeletedDialog(BuildContext context, AccountDeletedInfo info, {String? phone}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    animationStyle: AppTransitions.dialogStyle(context),
    builder: (_) => AccountDeletedDialog(info: info, phone: phone),
  );
}

/// Rides the dialog route's own animation (so the exit reverses it exactly): the shared 0.96 → 1 scale on top of
/// the route fade. No extra timers.
class _DialogRise extends StatelessWidget {
  const _DialogRise({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => PrilaDialogScale(child: child);
}

class AccountDeletedDialog extends ConsumerStatefulWidget {
  const AccountDeletedDialog({super.key, required this.info, this.phone});

  final AccountDeletedInfo info;
  final String? phone;

  @override
  ConsumerState<AccountDeletedDialog> createState() => _AccountDeletedDialogState();
}

class _AccountDeletedDialogState extends ConsumerState<AccountDeletedDialog> {
  /// Set when no mail app could open the link: the address was copied, say so inline.
  var _noMailApp = false;
  var _copied = false;

  String get _email {
    final fromServer = widget.info.supportEmail;
    if (fromServer.isNotEmpty) return fromServer;
    final cfg = ref.read(supportConfigProvider);
    return cfg.hasEmail ? cfg.email : '';
  }

  Future<void> _copy() async {
    HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: _email));
    if (mounted) setState(() => _copied = true);
  }

  Future<void> _emailSupport(AppLocalizations l10n) async {
    final email = _email;
    final phone = widget.phone?.trim();
    final body = (phone == null || phone.isEmpty) ? null : l10n.accountRestoreEmailBody(phone);
    final opened = await ref
        .read(externalLauncherProvider)
        .open(accountRestoreMailto(email, body: body), external: true);
    if (opened || !mounted) return;
    // No mail app: copy the address instead of failing silently.
    await Clipboard.setData(ClipboardData(text: email));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    setState(() {
      _noMailApp = true;
      _copied = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final canRestore = widget.info.canRequestRestore;
    final email = _email;
    final hasEmail = email.isNotEmpty;
    final reduced = PrilaMotion.reduced(context);
    final copyIcon = Icon(
      _copied ? LucideIcons.check : LucideIcons.copy,
      key: ValueKey(_copied),
      size: 18,
      color: _copied ? c.pickupGreen : null,
    );
    final note = _noMailApp
        ? Text(
            l10n.accountDeletedNoMailApp,
            key: const ValueKey('account-deleted-no-mail'),
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          )
        : _copied
        ? Text(
            l10n.accountDeletedEmailCopied,
            key: const ValueKey('account-deleted-copied'),
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          )
        : null;

    return PopScope(
      canPop: false,
      child: _DialogRise(
        child: AlertDialog(
          key: ValueKey(canRestore ? 'account-deleted-restorable' : 'account-deleted-permanent'),
          icon: Icon(canRestore ? LucideIcons.userX : LucideIcons.ban, color: c.textSecondary),
          title: Text(canRestore ? l10n.accountDeletedTitle : l10n.accountPermanentlyDeletedTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(canRestore ? l10n.accountDeletedRestoreBody : l10n.accountPermanentlyDeletedBody),
              if (canRestore && hasEmail) ...[
                const SizedBox(height: PrilaSpace.md),
                // Flat 1dp-bordered row with the address, always copyable.
                Container(
                  padding: const EdgeInsets.only(left: PrilaSpace.md),
                  decoration: BoxDecoration(
                    color: c.bgSecondary,
                    borderRadius: BorderRadius.circular(PrilaRadius.input),
                    border: Border.all(color: c.borderDefault),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.mail, size: 16, color: c.textSecondary),
                      const SizedBox(width: PrilaSpace.sm),
                      Expanded(
                        child: SelectableText(
                          email,
                          key: const ValueKey('account-deleted-email'),
                          style: text.bodyMedium,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('account-deleted-copy'),
                        tooltip: l10n.accountDeletedCopyEmail,
                        // Copy -> check: a quick cross-fade + pop, so the confirmation is felt, not just seen.
                        icon: reduced
                            ? copyIcon
                            : AnimatedSwitcher(
                                duration: PrilaMotion.fast,
                                switchInCurve: PrilaMotion.curve,
                                switchOutCurve: PrilaMotion.curve,
                                transitionBuilder: (child, a) => FadeTransition(
                                  opacity: a,
                                  child: ScaleTransition(scale: Tween(begin: 0.8, end: 1.0).animate(a), child: child),
                                ),
                                child: copyIcon,
                              ),
                        onPressed: _copy,
                      ),
                    ],
                  ),
                ),
                // The note grows the dialog smoothly instead of snapping its height (plain with reduce-motion:
                // a zero-duration AnimatedSize re-dirties its own layout).
                if (reduced)
                  if (note != null)
                    Padding(
                      padding: const EdgeInsets.only(top: PrilaSpace.sm),
                      child: note,
                    )
                  else
                    const SizedBox.shrink()
                else
                  AnimatedSize(
                    duration: PrilaMotion.normal,
                    curve: PrilaMotion.curve,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: PrilaMotion.fast,
                      switchInCurve: PrilaMotion.curve,
                      switchOutCurve: PrilaMotion.curve,
                      child: note == null
                          ? const SizedBox(width: double.infinity, key: ValueKey('account-deleted-note-none'))
                          : Padding(
                              key: ValueKey(note.key),
                              padding: const EdgeInsets.only(top: PrilaSpace.sm),
                              child: SizedBox(width: double.infinity, child: note),
                            ),
                    ),
                  ),
              ],
            ],
          ),
          actions: canRestore
              ? [
                  if (hasEmail)
                    TextButton(
                      key: const ValueKey('account-deleted-email-support'),
                      onPressed: () => _emailSupport(l10n),
                      child: Text(l10n.accountDeletedEmailSupport),
                    ),
                  TextButton(
                    key: const ValueKey('account-deleted-done'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.accountDeletedDone),
                  ),
                ]
              : [
                  TextButton(
                    key: const ValueKey('account-deleted-ok'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.accountDeletedOk),
                  ),
                ],
        ),
      ),
    );
  }
}
