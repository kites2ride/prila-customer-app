import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/application/rider_logout.dart';
import 'package:customer/features/account/domain/account_deleted_info.dart';
import 'package:customer/features/account/presentation/about_prila_page.dart';
import 'package:customer/features/account/presentation/account_deleted_dialog.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Settings: Profile, Saved Places, About, Logout, Delete Account.
/// (Dark mode and Language live only under App & More on the Account tab.)
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

enum _SettingsBusy { logout, deleteAccount }

class _SettingsPageState extends ConsumerState<SettingsPage> {
  /// Logout / Delete account in flight (dialog open or API running): both rows ignore taps, so a fast
  /// double-tap can never open a second dialog or fire a duplicate API call.
  _SettingsBusy? _busy;

  Future<void> _guard(_SettingsBusy which, Future<void> Function() run) async {
    if (_busy != null) return;
    setState(() => _busy = which);
    try {
      await run();
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final error = Theme.of(context).colorScheme.error;
    final phone = ref.watch(riderPhoneProvider).valueOrNull?.trim();
    final phoneText = (phone == null || phone.isEmpty)
        ? null
        : (RegExp(r'^\d{10}$').hasMatch(phone) ? '+91 ${phone.substring(0, 5)} ${phone.substring(5)}' : phone);

    Future<bool> confirm({required String title, required String body, required String action, bool danger = false}) async {
      final ok = await showPrilaDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l10n.cancel)),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: danger ? TextButton.styleFrom(foregroundColor: error) : null,
              child: Text(action),
            ),
          ],
        ),
      );
      return ok == true;
    }

    final logoutFlow = ref.read(riderLogoutFlowProvider);

    Future<void> logout() => _guard(_SettingsBusy.logout, () async {
      final messenger = ScaffoldMessenger.of(context);
      final blocked = l10n.logoutBlockedActiveRide;
      final checkFailed = l10n.logoutCheckFailed;
      // Never mid-ride (same as the pilot app): checked before the dialog, and again by the flow.
      if (await logoutFlow.blockedByKnownRide()) {
        messenger.showSnackBar(SnackBar(content: Text(blocked)));
        return;
      }
      if (!context.mounted) return;
      if (!await confirm(title: l10n.logoutConfirmTitle, body: l10n.logoutConfirmBody, action: l10n.logout)) return;
      switch (await logoutFlow.run()) {
        case RiderLogoutResult.blockedActiveRide:
          messenger.showSnackBar(SnackBar(content: Text(blocked)));
        case RiderLogoutResult.checkFailed:
          messenger.showSnackBar(SnackBar(content: Text(checkFailed)));
        case RiderLogoutResult.signedOut:
          if (context.mounted) context.go('/login');
      }
    });

    Future<void> deleteAccount() => _guard(_SettingsBusy.deleteAccount, () async {
      // Restore already used once: the warning must say deletion is permanent. The profile is usually
      // cached already; never wait long for it (offline → null → the standard warning).
      final profile = await ref
          .read(accountProfileProvider.future)
          .timeout(const Duration(seconds: 3), onTimeout: () => null);
      if (!context.mounted) return;
      if (!await confirm(
        title: l10n.settingsDeleteAccountTitle,
        body: profile?.accountRestoreUsed == true
            ? l10n.settingsDeleteAccountBodyPermanent
            : l10n.settingsDeleteAccountBody,
        action: l10n.settingsDeleteAccountAction,
        danger: true,
      )) {
        return;
      }
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final activeRide = l10n.deleteAccountActiveRide;
      final failed = l10n.deleteAccountFailed;
      final AccountDeletedInfo info;
      try {
        info = await ref.read(supportRepositoryProvider).deleteAccount();
      } on AppFailure catch (e) {
        messenger.showSnackBar(SnackBar(
          content: Text(e.code == 'ACTIVE_RIDE_IN_PROGRESS' ? activeRide : failed),
        ));
        return;
      }
      // The account is already closed server-side: tell the rider how (and whether) it can come back,
      // then clear local state and leave for /login.
      if (context.mounted) await showAccountDeletedDialog(context, info, phone: phoneText);
      // The server refuses deletion during a live ride, so a stale local ride must not block this.
      await logoutFlow.run(force: true);
      if (context.mounted) context.go('/login');
    });

    final busy = _busy != null;
    return Scaffold(
      backgroundColor: c.bgScreen,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.lg, PrilaSpace.xl),
          children: [
            PrilaMaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SupportAppBar(
                    title: l10n.settingsTitle,
                    pill: OutlinePill(
                      label: l10n.settingsHelpButton,
                      icon: LucideIcons.circleHelp,
                      onTap: () => HelpRouter.open(context, const HelpContext.general()),
                    ),
                  ),
                  const SizedBox(height: PrilaSpace.lg),
                  SectionLabel(l10n.settingsGeneral),
                  FlatCard(
                    children: [
                      NavRow(
                        icon: LucideIcons.user,
                        title: l10n.profileTitle,
                        subtitle: phoneText,
                        onTap: () => context.push('/profile'),
                      ),
                      NavRow(
                        icon: LucideIcons.heart,
                        title: l10n.savedPlaces,
                        subtitle: l10n.manageFavourites,
                        onTap: () => context.push('/saved-places'),
                      ),
                      NavRow(
                        icon: LucideIcons.smartphone,
                        title: l10n.appShortcuts,
                        subtitle: l10n.appShortcutsSub,
                        onTap: () => context.push('/settings/shortcuts'),
                      ),
                    ],
                  ),
                  const SizedBox(height: PrilaSpace.xl),
                  SectionLabel(l10n.settingsOthers),
                  FlatCard(
                    children: [
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snap) => NavRow(
                          icon: LucideIcons.info,
                          title: l10n.about,
                          subtitle: 'v${snap.data?.version ?? '1.0.0'}',
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutPrilaPage())),
                        ),
                      ),
                      NavRow(
                        key: const ValueKey('settings-logout'),
                        icon: LucideIcons.logOut,
                        title: l10n.logout,
                        loading: _busy == _SettingsBusy.logout,
                        onTap: busy ? null : logout,
                      ),
                      NavRow(
                        key: const ValueKey('settings-delete-account'),
                        icon: LucideIcons.trash2,
                        title: l10n.deleteAccount,
                        color: error,
                        loading: _busy == _SettingsBusy.deleteAccount,
                        onTap: busy ? null : deleteAccount,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
