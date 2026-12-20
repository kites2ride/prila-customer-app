import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/support/domain/faq_content.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/support/presentation/raise_ticket_sheet.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// One question: bold title, bulleted answer, "Was it helpful?" Yes/No, Raise a Ticket, helpline Call / WhatsApp.
class FaqDetailPage extends ConsumerStatefulWidget {
  const FaqDetailPage({
    super.key,
    required this.item,
    this.help = const HelpContext.general(),
  });
  final FaqItem item;
  final HelpContext help;

  @override
  ConsumerState<FaqDetailPage> createState() => _FaqDetailPageState();
}

class _FaqDetailPageState extends ConsumerState<FaqDetailPage> {
  bool? _helpful;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final cfg = ref.watch(supportConfigProvider);
    final launcher = ref.read(externalLauncherProvider);

    return Scaffold(
      backgroundColor: c.bgScreen,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                PrilaSpace.lg,
                PrilaSpace.sm,
                PrilaSpace.lg,
                0,
              ),
              child: SupportAppBar(title: l10n.faqsTitle),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(PrilaSpace.lg),
                children: [
                  PrilaMaxWidth(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.item.question,
                          style: text.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: PrilaSpace.lg),
                        for (final b in widget.item.bullets)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: PrilaSpace.sm,
                            ),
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
                                    b,
                                    style: text.bodyMedium?.copyWith(
                                      color: c.textSecondary,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: c.bgPrimary,
                border: Border(top: BorderSide(color: c.borderDefault)),
              ),
              padding: const EdgeInsets.all(PrilaSpace.lg),
              child: PrilaMaxWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.faqHelpful,
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_helpful == null) ...[
                          _VoteChip(
                            label: l10n.faqYes,
                            onTap: () => setState(() => _helpful = true),
                          ),
                          const SizedBox(width: PrilaSpace.sm),
                          _VoteChip(
                            label: l10n.faqNo,
                            onTap: () => setState(() => _helpful = false),
                          ),
                        ] else
                          Text(l10n.faqThanks, style: text.bodySmall),
                      ],
                    ),
                    const SizedBox(height: PrilaSpace.md),
                    PrilaButton(
                      label: l10n.raiseTicket,
                      icon: LucideIcons.ticket,
                      onPressed: () => showRaiseTicketSheet(
                        context,
                        rideId: widget.help.rideId,
                      ),
                    ),
                    const SizedBox(height: PrilaSpace.sm),
                    if (cfg.hasPhone || cfg.hasWhatsApp)
                      Row(
                        children: [
                          if (cfg.hasPhone)
                            Expanded(
                              child: PrilaButton(
                                label: l10n.helplineCall,
                                icon: LucideIcons.phone,
                                kind: PrilaButtonKind.secondary,
                                onPressed: () => dialSupport(
                                  context,
                                  cfg,
                                  launcher: launcher,
                                ),
                              ),
                            ),
                          if (cfg.hasPhone && cfg.hasWhatsApp)
                            const SizedBox(width: PrilaSpace.sm),
                          if (cfg.hasWhatsApp)
                            Expanded(
                              child: PrilaButton(
                                label: l10n.helplineWhatsApp,
                                icon: LucideIcons.messageCircle,
                                kind: PrilaButtonKind.secondary,
                                onPressed: () => whatsAppSupport(
                                  context,
                                  cfg,
                                  launcher: launcher,
                                  message: widget.help.rideId == null
                                      ? null
                                      : l10n.helpWhatsAppRideMessage(
                                          widget.help.rideId!,
                                        ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoteChip extends StatelessWidget {
  const _VoteChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(PrilaRadius.pill),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PrilaRadius.pill),
          border: Border.all(color: c.borderDefault),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
