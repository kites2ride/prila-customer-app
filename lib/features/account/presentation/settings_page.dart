import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/account/presentation/about_prila_page.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/safety/presentation/refresh_pin_button.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Settings: Profile, Saved Places, About, Logout, Delete Account.
/// (Dark mode and Language live only under App & More on the Account tab.)
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final error = Theme.of(context).colorScheme.error;
    final phone = ref.watch(riderPhoneProvider).valueOrNull?.trim();
    final phoneText = (phone == null || phone.isEmpty)
        ? null
        : (RegExp(r'^\d{10}$').hasMatch(phone) ? '+91 ${phone.substring(0, 5)} ${phone.substring(5)}' : phone);

    Future<bool> confirm({required String title, required String body, required String action, bool danger = false}) async {
      final ok = await showDialog<bool>(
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

    Future<void> signOut() async {
      await ref.read(authRepositoryProvider).logout();
      ref.invalidate(authSessionProvider);
      ref.invalidate(myPlacesProvider); // the next rider must never see this rider's recents
      ref.invalidate(cachedMyPlacesProvider);
      ref.invalidate(seenCouponsProvider);
      if (context.mounted) context.go('/login');
    }

    Future<void> logout() async {
      if (!await confirm(title: l10n.logoutConfirmTitle, body: l10n.logoutConfirmBody, action: l10n.logout)) return;
      await signOut();
    }

    Future<void> deleteAccount() async {
      if (!await confirm(
        title: l10n.settingsDeleteAccountTitle,
        body: l10n.settingsDeleteAccountBody,
        action: l10n.settingsDeleteAccountAction,
        danger: true,
      )) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      final activeRide = l10n.deleteAccountActiveRide;
      final failed = l10n.deleteAccountFailed;
      try {
        await ref.read(supportRepositoryProvider).deleteAccount();
      } on AppFailure catch (e) {
        messenger.showSnackBar(SnackBar(
          content: Text(e.code == 'ACTIVE_RIDE_IN_PROGRESS' ? activeRide : failed),
        ));
        return;
      }
      await signOut();
    }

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
                  SectionLabel(l10n.settingsSafety),
                  const RidePinSettingsCard(),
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
                      NavRow(icon: LucideIcons.logOut, title: l10n.logout, onTap: logout),
                      NavRow(icon: LucideIcons.trash2, title: l10n.deleteAccount, color: error, onTap: deleteAccount),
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
