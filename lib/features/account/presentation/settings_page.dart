import 'package:flutter/material.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/locale/locale_controller.dart';
import 'package:customer/core/support/call_support.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/theme/theme_mode_controller.dart';
import 'package:customer/features/account/presentation/account_tab.dart'
    show pickLanguage;
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Settings: Profile, Favourites, Dark mode, Language, About, and Logout.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static const _danger = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final phone = ref.watch(riderPhoneProvider).valueOrNull?.trim();
    final phoneText = (phone == null || phone.isEmpty)
        ? null
        : (RegExp(r'^\d{10}$').hasMatch(phone) ? '+91 $phone' : phone);

    Future<bool> confirm({
      required String title,
      required String body,
      required String action,
    }) async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(foregroundColor: _danger),
              child: Text(action),
            ),
          ],
        ),
      );
      return ok == true;
    }

    Future<void> logout() async {
      if (!await confirm(
        title: l10n.logoutConfirmTitle,
        body: l10n.logoutConfirmBody,
        action: l10n.logout,
      ))
        return;
      await ref.read(authRepositoryProvider).logout();
      ref.invalidate(authSessionProvider);
      ref.invalidate(
        myPlacesProvider,
      ); // the next rider must never see this rider's recents
      ref.invalidate(cachedMyPlacesProvider);
      ref.invalidate(seenCouponsProvider);
      if (context.mounted) context.go('/login');
    }

    return Scaffold(
      backgroundColor: c.bgSecondary,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.lg,
            PrilaSpace.sm,
            PrilaSpace.lg,
            PrilaSpace.xl,
          ),
          children: [
            PrilaMaxWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        icon: const Icon(LucideIcons.arrowLeft),
                        onPressed: () => context.pop(),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l10n.settingsTitle,
                          style: text.titleLarge?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _HelpPill(
                        label: l10n.helpTitle,
                        onTap: () => callSupport(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: PrilaSpace.lg),
                  _SectionLabel(l10n.settingsGeneral),
                  _Card(
                    dark: dark,
                    children: [
                      _Row(
                        icon: LucideIcons.user,
                        title: l10n.profileTitle,
                        subtitle: phoneText,
                        trailing: const _Chevron(),
                        onTap: () => context.push('/profile'),
                      ),
                      _Row(
                        icon: LucideIcons.heart,
                        title: l10n.favourites,
                        subtitle: l10n.manageFavourites,
                        trailing: const _Chevron(),
                        onTap: () => context.push('/saved-places'),
                      ),
                      _Row(
                        icon: dark ? LucideIcons.moon : LucideIcons.sun,
                        title: l10n.darkMode,
                        trailing: Switch(
                          value: mode == ThemeMode.dark,
                          onChanged: (_) =>
                              ref.read(themeModeProvider.notifier).toggle(),
                        ),
                        onTap: () =>
                            ref.read(themeModeProvider.notifier).toggle(),
                      ),
                      _Row(
                        icon: LucideIcons.languages,
                        title: l10n.language,
                        subtitle: locale.languageCode == 'te'
                            ? l10n.langTelugu
                            : l10n.langEnglish,
                        trailing: const _Chevron(),
                        onTap: () => pickLanguage(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: PrilaSpace.xl),
                  _SectionLabel(l10n.settingsOthers),
                  _Card(
                    dark: dark,
                    children: [
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snap) => _Row(
                          icon: LucideIcons.info,
                          title: l10n.about,
                          subtitle: 'v${snap.data?.version ?? '1.0.0'}',
                          trailing: const _Chevron(),
                          onTap: () {},
                        ),
                      ),
                      _Row(
                        icon: LucideIcons.logOut,
                        title: l10n.logout,
                        trailing: const _Chevron(),
                        onTap: logout,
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

class _HelpPill extends StatelessWidget {
  const _HelpPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PrilaRadius.pill),
            border: Border.all(color: c.borderStrong),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.circleHelp, size: 18, color: c.textPrimary),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      label.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: context.prilaColors.textMuted,
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.dark, required this.children});
  final bool dark;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.borderNav),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 58,
                endIndent: 16,
                color: c.dividerSoft,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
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
                Icon(icon, size: 22, color: c.textPrimary),
                const SizedBox(width: PrilaSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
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

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Icon(
    LucideIcons.chevronRight,
    size: 18,
    color: context.prilaColors.textMuted,
  );
}
