import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Privacy Policy, Terms of Use (https links from the server `support` config) and Open-Source Licenses.
class AboutPrilaPage extends ConsumerWidget {
  const AboutPrilaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final boot = ref.watch(bootstrapProvider).valueOrNull;

    Future<void> open(String? url) async {
      final uri = url == null ? null : Uri.tryParse(url);
      final ok = uri != null && uri.scheme == 'https' && await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.aboutLinkUnavailable)));
      }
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
                  SupportAppBar(title: l10n.aboutPrilaTitle),
                  const SizedBox(height: PrilaSpace.lg),
                  FlatCard(
                    children: [
                      NavRow(icon: LucideIcons.shield, title: l10n.aboutPrivacyPolicy, onTap: () => open(boot?.privacyUrl ?? kDefaultPrivacyUrl)),
                      NavRow(icon: LucideIcons.fileText, title: l10n.aboutTermsOfUse, onTap: () => open(boot?.termsUrl ?? kDefaultTermsUrl)),
                      NavRow(
                        icon: LucideIcons.scale,
                        title: l10n.aboutLicenses,
                        onTap: () async {
                          final info = await PackageInfo.fromPlatform();
                          if (!context.mounted) return;
                          showLicensePage(context: context, applicationName: 'Prila', applicationVersion: info.version);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: PrilaSpace.xl),
                  Center(
                    child: FutureBuilder<PackageInfo>(
                      future: PackageInfo.fromPlatform(),
                      builder: (context, snap) => Text(
                        'Prila v${snap.data?.version ?? '1.0.0'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.textMuted),
                      ),
                    ),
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
