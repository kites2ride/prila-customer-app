import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/features/chat/application/ride_chat_controller.dart';
import 'package:customer/features/chat/domain/chat_message.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Text-only chat with the ride's Captain (`/ride/:id/chat`). Open from pilot assignment until the trip starts;
/// afterwards the log stays readable and the input is replaced by a notice.
class RideChatPage extends ConsumerStatefulWidget {
  const RideChatPage({super.key, required this.rideId});
  final String rideId;

  @override
  ConsumerState<RideChatPage> createState() => _RideChatPageState();
}

class _RideChatPageState extends ConsumerState<RideChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _shown = 0;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final err = await ref.read(rideChatProvider(widget.rideId).notifier).send(text);
    if (!mounted) return;
    if (err == null) {
      if (text == _input.text) _input.clear();
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(chatErrorText(l10n, err))));
  }

  void _scrollToEndSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final chat = ref.watch(rideChatProvider(widget.rideId));
    final ride = ref.watch(rideSessionProvider.select((s) => s.valueOrNull));
    final pilotName = ride != null && ride['id'] == widget.rideId
        ? ((ride['pilot'] as Map?)?['name'] as String?)?.trim()
        : null;

    if (chat.messages.length != _shown) {
      _shown = chat.messages.length;
      _scrollToEndSoon();
    }

    final Widget body;
    if (chat.loading) {
      body = const Padding(padding: EdgeInsets.all(PrilaSpace.lg), child: ShimmerLoader());
    } else if (chat.error != null) {
      body = ErrorState(
        message: errorText(l10n, chat.error!),
        onRetry: () => ref.read(rideChatProvider(widget.rideId).notifier).refresh(),
      );
    } else if (chat.messages.isEmpty) {
      body = EmptyState(message: l10n.chatEmpty, icon: LucideIcons.messageCircle);
    } else {
      body = ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(PrilaSpace.screenH, PrilaSpace.md, PrilaSpace.screenH, PrilaSpace.md),
        itemCount: chat.messages.length,
        itemBuilder: (_, i) => _Bubble(message: chat.messages[i], mine: chat.messages[i].senderRole == 'rider'),
      );
    }

    return Scaffold(
      backgroundColor: c.bgScreen,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.chatWithCaptain, style: text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (pilotName != null && pilotName.isNotEmpty)
              Text(pilotName, style: text.bodySmall?.copyWith(color: c.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: body),
            if (!chat.loading && chat.error == null)
              chat.canSend
                  ? _Composer(
                      controller: _input,
                      sending: chat.sending,
                      quickReplies: [
                        l10n.chatQuickWhereAreYou,
                        l10n.chatQuickAtPickup,
                        l10n.chatQuickComingNow,
                        l10n.chatQuickWait2,
                        l10n.chatQuickCallMe,
                      ],
                      onSend: _send,
                    )
                  : _ClosedNotice(text: chat.enabled ? l10n.chatClosed : l10n.chatUnavailable),
          ],
        ),
      ),
    );
  }
}

/// Localized line for a failed send.
String chatErrorText(AppLocalizations l10n, Object error) {
  if (error is AppFailure) {
    switch (error.code) {
      case 'CHAT_CLOSED':
        return l10n.chatClosed;
      case 'CHAT_DISABLED':
        return l10n.chatUnavailable;
    }
  }
  return errorText(l10n, error);
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});
  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final time = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(message.createdAt.toLocal()));
    final fg = mine ? c.textOnAccent : c.textPrimary;
    return Align(
      alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Container(
          margin: const EdgeInsets.only(bottom: PrilaSpace.sm),
          padding: const EdgeInsets.fromLTRB(PrilaSpace.md, PrilaSpace.sm, PrilaSpace.md, PrilaSpace.xs + 2),
          decoration: BoxDecoration(
            color: mine ? c.brandAccent : c.bgPrimary,
            borderRadius: BorderRadius.circular(PrilaRadius.card),
            border: Border.all(color: mine ? c.brandAccent : c.borderDefault),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: double.infinity,
                child: Text(message.body, style: text.bodyLarge?.copyWith(color: fg)),
              ),
              const SizedBox(height: 2),
              Text(time, style: text.labelSmall?.copyWith(color: fg.withValues(alpha: 0.75))),
            ],
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.quickReplies,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final List<String> quickReplies;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    return Container(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        border: Border(top: BorderSide(color: c.borderDefault)),
      ),
      padding: const EdgeInsets.fromLTRB(0, PrilaSpace.sm, 0, PrilaSpace.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            container: true,
            label: l10n.chatQuickRepliesLabel,
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.screenH),
                itemCount: quickReplies.length,
                separatorBuilder: (_, __) => const SizedBox(width: PrilaSpace.sm),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(quickReplies[i]),
                  onPressed: sending ? null : () => onSend(quickReplies[i]),
                  backgroundColor: c.bgSecondary,
                  side: BorderSide(color: c.borderDefault),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PrilaRadius.pill)),
                ),
              ),
            ),
          ),
          const SizedBox(height: PrilaSpace.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.screenH),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    onSubmitted: sending ? null : onSend,
                    decoration: InputDecoration(hintText: l10n.chatMessageHint, counterText: ''),
                  ),
                ),
                const SizedBox(width: PrilaSpace.sm),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (_, v, __) {
                    final enabled = !sending && v.text.trim().isNotEmpty;
                    return Tooltip(
                      message: l10n.chatSend,
                      child: Semantics(
                        button: true,
                        label: l10n.chatSend,
                        excludeSemantics: true,
                        child: Material(
                          color: enabled ? c.brandAccent : c.bgSecondary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: enabled ? () => onSend(controller.text) : null,
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: sending
                                  ? Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: CircularProgressIndicator(strokeWidth: 2, color: c.textSecondary),
                                    )
                                  : Icon(LucideIcons.sendHorizontal, size: 20, color: enabled ? c.textOnAccent : c.textDisabled),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosedNotice extends StatelessWidget {
  const _ClosedNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.bgSecondary,
        border: Border(top: BorderSide(color: c.borderDefault)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.screenH, vertical: PrilaSpace.lg),
      child: Row(
        children: [
          Icon(LucideIcons.lock, size: 18, color: c.textSecondary),
          const SizedBox(width: PrilaSpace.sm),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.textSecondary))),
        ],
      ),
    );
  }
}
