import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/support/data/support_repository.dart';
import 'package:customer/features/support/domain/support_ticket.dart';
import 'package:customer/features/support/presentation/my_conversations_page.dart';
import 'package:customer/l10n/app_localizations.dart';

Future<void> showRaiseTicketSheet(BuildContext context, {String? rideId}) =>
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => RaiseTicketSheet(rideId: rideId),
    );

/// Category + subject + description; submits `POST /rider/support/tickets` and refreshes the list.
class RaiseTicketSheet extends ConsumerStatefulWidget {
  const RaiseTicketSheet({super.key, this.rideId});

  /// Set when help was opened for a ride; sent with the ticket so support sees which ride.
  final String? rideId;

  @override
  ConsumerState<RaiseTicketSheet> createState() => _RaiseTicketSheetState();
}

class _RaiseTicketSheetState extends ConsumerState<RaiseTicketSheet> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _category = kTicketCategories.first;
  bool _busy = false;
  bool _submitted = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final subject = _subject.text.trim();
    final message = _message.text.trim();
    if (subject.isEmpty || message.isEmpty || _busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(supportRepositoryProvider)
          .createTicket(
            category: _category,
            subject: subject,
            message: message,
            rideId: widget.rideId,
          );
      ref.invalidate(supportTicketsProvider);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.ticketRaised)));
    } on AppFailure {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.ticketRaiseFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PrilaSpace.lg,
        0,
        PrilaSpace.lg,
        PrilaSpace.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.raiseTicket,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: PrilaSpace.lg),
            Text(
              l10n.ticketCategoryLabel,
              style: text.labelLarge?.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: PrilaSpace.sm),
            Wrap(
              spacing: PrilaSpace.sm,
              runSpacing: PrilaSpace.sm,
              children: [
                for (final cat in kTicketCategories)
                  ChoiceChip(
                    label: Text(ticketCategoryLabel(l10n, cat)),
                    selected: _category == cat,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _category = cat),
                  ),
              ],
            ),
            const SizedBox(height: PrilaSpace.lg),
            TextField(
              controller: _subject,
              maxLength: 120,
              enabled: !_busy,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.ticketSubjectLabel,
                errorText: _submitted && _subject.text.trim().isEmpty
                    ? l10n.ticketFieldRequired
                    : null,
              ),
            ),
            const SizedBox(height: PrilaSpace.sm),
            TextField(
              controller: _message,
              maxLength: 1000,
              minLines: 3,
              maxLines: 5,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: l10n.ticketDescriptionLabel,
                alignLabelWithHint: true,
                errorText: _submitted && _message.text.trim().isEmpty
                    ? l10n.ticketFieldRequired
                    : null,
              ),
            ),
            const SizedBox(height: PrilaSpace.md),
            PrilaButton(
              label: l10n.ticketSubmit,
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
