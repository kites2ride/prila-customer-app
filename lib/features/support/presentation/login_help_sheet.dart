import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/l10n/app_localizations.dart';

Future<void> showLoginHelpSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const LoginHelpSheet(),
    );

/// Pre-login help: OTP troubleshooting, support hours, Call / WhatsApp. Makes no authenticated calls
/// (the support config endpoint is public), so it works before the rider has a session.
class LoginHelpSheet extends ConsumerWidget {
  const LoginHelpSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final cfg =
        ref.watch(supportConfigProvider).valueOrNull ?? const SupportConfig();
    final hours =
        Localizations.localeOf(context).languageCode == 'te' &&
            cfg.hoursTe.isNotEmpty
        ? cfg.hoursTe
        : cfg.hoursEn;
    final tips = [
      l10n.loginHelpOtp1,
      l10n.loginHelpOtp2,
      l10n.loginHelpOtp3,
      l10n.loginHelpOtp4,
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        PrilaSpace.lg,
        0,
        PrilaSpace.lg,
        PrilaSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.loginHelpTitle,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: PrilaSpace.lg),
          Text(
            l10n.loginHelpOtpHeading,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: PrilaSpace.sm),
          for (final t in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: PrilaSpace.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 8,
                      right: PrilaSpace.md,
                    ),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: c.textSecondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      t,
                      style: text.bodyMedium?.copyWith(
                        color: c.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (hours.isNotEmpty) ...[
            const SizedBox(height: PrilaSpace.sm),
            Container(
              padding: const EdgeInsets.all(PrilaSpace.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(PrilaRadius.card),
                border: Border.all(color: c.borderDefault),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.clock, size: 20, color: c.textPrimary),
                  const SizedBox(width: PrilaSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.loginHelpHours,
                          style: text.labelMedium?.copyWith(color: c.textMuted),
                        ),
                        Text(
                          hours,
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: PrilaSpace.lg),
          PrilaButton(
            label: l10n.callSupport,
            icon: LucideIcons.phone,
            onPressed: cfg.hasPhone ? () => dialSupport(context, cfg) : null,
          ),
          const SizedBox(height: PrilaSpace.sm),
          PrilaButton(
            label: l10n.whatsAppSupport,
            icon: LucideIcons.messageCircle,
            kind: PrilaButtonKind.secondary,
            onPressed: cfg.hasWhatsApp || cfg.hasPhone
                ? () => whatsAppSupport(context, cfg)
                : null,
          ),
        ],
      ),
    );
  }
}
