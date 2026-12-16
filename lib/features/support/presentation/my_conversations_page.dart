import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/support/domain/support_ticket.dart';
import 'package:customer/features/support/presentation/raise_ticket_sheet.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

String ticketCategoryLabel(AppLocalizations l, String category) =>
    switch (category) {
      'RIDE_FARE' => l.faqTopicRides,
      'ACCOUNT_APP' => l.faqTopicAccount,
      'REFERRALS' => l.faqTopicReferrals,
      'SAFETY' => l.faqTopicSafety,
      _ => l.ticketCategoryOther,
    };

/// "My Conversations": the rider's support tickets (`GET /rider/support/tickets`).
class MyConversationsPage extends ConsumerWidget {
  const MyConversationsPage({super.key, this.rideId});

  /// Carried into new tickets when help was opened for a ride.
  final String? rideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final tickets = ref.watch(supportTicketsProvider);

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
              child: SupportAppBar(title: l10n.myConversationsTitle),
            ),
            Expanded(
              child: tickets.when(
                loading: () => ListView(
                  padding: const EdgeInsets.all(PrilaSpace.lg),
                  children: const [
                    SkeletonBox(height: 120, radius: 16),
                    SizedBox(height: PrilaSpace.md),
                    SkeletonBox(height: 120, radius: 16),
                  ],
                ),
                error: (_, _) => ErrorState(
                  message: l10n.ticketsLoadError,
                  onRetry: () => ref.invalidate(supportTicketsProvider),
                ),
                data: (items) => items.isEmpty
                    ? _EmptyTickets(
                        onRaise: () =>
                            showRaiseTicketSheet(context, rideId: rideId),
                      )
                    : RefreshIndicator(
                        onRefresh: () async =>
                            ref.refresh(supportTicketsProvider.future),
                        child: ListView.separated(
                          padding: const EdgeInsets.all(PrilaSpace.lg),
                          itemCount: items.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: PrilaSpace.md),
                          itemBuilder: (_, i) => i == items.length
                              ? PrilaButton(
                                  label: l10n.raiseTicket,
                                  icon: LucideIcons.ticket,
                                  onPressed: () => showRaiseTicketSheet(
                                    context,
                                    rideId: rideId,
                                  ),
                                )
                              : PrilaMaxWidth(
                                  child: _TicketCard(ticket: items[i]),
                                ),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Image-free empty state: bordered circle + ticket icon, title, subtitle, CTA.
class _EmptyTickets extends StatelessWidget {
  const _EmptyTickets({required this.onRaise});
  final VoidCallback onRaise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PrilaSpace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const Key('tickets-empty-icon'),
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: c.borderDefault),
              ),
              child: Icon(LucideIcons.ticket, size: 28, color: c.textSecondary),
            ),
            const SizedBox(height: PrilaSpace.lg),
            Text(
              l10n.ticketsEmptyTitle,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: PrilaSpace.xs),
            Text(
              l10n.ticketsEmptyBody,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: PrilaSpace.xl),
            PrilaButton(label: l10n.raiseTicket, onPressed: onRaise),
          ],
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});
  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final when = ticket.createdAt == null
        ? null
        : DateFormat.yMMMd(Localizations.localeOf(context).toString())
              .add_jm()
              .format(ticket.createdAt!);
    final resolved = ticket.isResolved;

    Widget badge(
      String label, {
      required Color bg,
      required Color fg,
      Color? border,
    }) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Text(
        label,
        style: text.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.ticketCode,
                  style: text.labelMedium?.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              badge(
                resolved ? l10n.ticketStatusResolved : l10n.ticketStatusOpen,
                bg: resolved ? c.pickupGreenSoft : c.brandAccentSoft,
                fg: resolved ? c.pickupGreen : c.brandAccent,
              ),
            ],
          ),
          const SizedBox(height: PrilaSpace.sm),
          Text(
            ticket.subject,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: PrilaSpace.sm),
          Wrap(
            spacing: PrilaSpace.sm,
            runSpacing: PrilaSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              badge(
                ticketCategoryLabel(l10n, ticket.category),
                bg: c.bgSecondary,
                fg: c.textSecondary,
                border: c.borderDefault,
              ),
              if (when != null)
                Text(when, style: text.bodySmall?.copyWith(color: c.textMuted)),
            ],
          ),
          if (ticket.adminReply != null) ...[
            const SizedBox(height: PrilaSpace.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(PrilaSpace.md),
              decoration: BoxDecoration(
                color: c.bgSecondary,
                borderRadius: BorderRadius.circular(PrilaRadius.input),
                border: Border.all(color: c.borderDefault),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.ticketReplyLabel,
                    style: text.labelSmall?.copyWith(
                      color: c.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(ticket.adminReply!, style: text.bodyMedium),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
