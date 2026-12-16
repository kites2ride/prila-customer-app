import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/support/domain/faq_content.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/support/presentation/faq_detail_page.dart';
import 'package:customer/features/support/presentation/my_conversations_page.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// FAQs: four topics, each opening a list of questions. `Tickets` opens My Conversations.
/// [help] says where the rider came from: a ride shows a Ride ID pill, lists trip/fare/safety topics first and
/// passes the ride into tickets and the WhatsApp message.
class FaqsPage extends StatelessWidget {
  const FaqsPage({super.key, this.help = const HelpContext.general()});
  final HelpContext help;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final all = faqTopics(l10n);
    final topics = [
      for (final id in help.priorityTopics) ...all.where((t) => t.id == id),
      ...all.where((t) => !help.priorityTopics.contains(t.id)),
    ];
    final rideId = help.rideId;
    return Scaffold(
      backgroundColor: context.prilaColors.bgScreen,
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
                  SupportAppBar(
                    title: l10n.faqsTitle,
                    pill: OutlinePill(
                      label: l10n.ticketsButton,
                      icon: LucideIcons.ticket,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => MyConversationsPage(rideId: rideId),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: PrilaSpace.lg),
                  if (rideId != null) ...[
                    RideContextPill(rideId: rideId),
                    const SizedBox(height: PrilaSpace.lg),
                  ],
                  SectionLabel(l10n.faqsTopics, upper: false),
                  FlatCard(
                    children: [
                      for (final t in topics)
                        NavRow(
                          icon: t.icon,
                          title: t.title,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  FaqTopicPage(topic: t, help: help),
                            ),
                          ),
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

/// The questions in one topic.
class FaqTopicPage extends StatelessWidget {
  const FaqTopicPage({
    super.key,
    required this.topic,
    this.help = const HelpContext.general(),
  });
  final FaqTopic topic;
  final HelpContext help;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.prilaColors.bgScreen,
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
                SupportAppBar(title: topic.title),
                const SizedBox(height: PrilaSpace.lg),
                FlatCard(
                  dividerIndent: PrilaSpace.lg,
                  children: [
                    for (final q in topic.items)
                      _QuestionRow(
                        text: q.question,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FaqDetailPage(item: q, help: help),
                          ),
                        ),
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

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PrilaSpace.lg,
          vertical: PrilaSpace.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: PrilaSpace.sm),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: context.prilaColors.textMuted,
            ),
          ],
        ),
      ),
    ),
  );
}
