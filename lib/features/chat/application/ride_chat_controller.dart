import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/chat/data/chat_repository.dart';
import 'package:customer/features/chat/domain/chat_message.dart';
import 'package:customer/features/rides/application/ride_session.dart';

class RideChatState {
  const RideChatState({
    this.messages = const [],
    this.loading = true,
    this.error,
    this.canSend = false,
    this.enabled = true,
    this.status,
    this.sending = false,
  });

  final List<ChatMessage> messages;
  final bool loading;

  /// Last load/poll failure while nothing is shown yet (the screen shows ErrorState with retry).
  final Object? error;
  final bool canSend;
  final bool enabled;
  final String? status;
  final bool sending;

  RideChatState copyWith({
    List<ChatMessage>? messages,
    bool? loading,
    Object? error,
    bool clearError = false,
    bool? canSend,
    bool? enabled,
    String? status,
    bool? sending,
  }) => RideChatState(
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    canSend: canSend ?? this.canSend,
    enabled: enabled ?? this.enabled,
    status: status ?? this.status,
    sending: sending ?? this.sending,
  );
}

/// One ride's chat while its screen is open: REST poll every [pollEvery] (same pattern as the live ride screen),
/// stopping once the ride is over. Disposed with the screen.
final rideChatProvider = StateNotifierProvider.autoDispose
    .family<RideChatController, RideChatState, String>(
      (ref, rideId) => RideChatController(ref.watch(chatRepositoryProvider), rideId),
    );

class RideChatController extends StateNotifier<RideChatState> {
  RideChatController(this._repo, this.rideId, {this.pollEvery = const Duration(seconds: 3)})
    : super(const RideChatState()) {
    unawaited(refresh());
    _timer = Timer.periodic(pollEvery, (_) => _poll());
  }

  final ChatRepository _repo;
  final String rideId;
  final Duration pollEvery;
  Timer? _timer;
  bool _inFlight = false;

  Future<void> refresh() async {
    state = state.copyWith(loading: state.messages.isEmpty, clearError: true);
    await _poll(full: true);
  }

  Future<void> _poll({bool full = false}) async {
    if (_inFlight || !mounted) return;
    _inFlight = true;
    try {
      final last = state.messages.isEmpty ? null : state.messages.last.createdAt;
      final page = await _repo.list(rideId, after: full ? null : last);
      if (!mounted) return;
      state = state.copyWith(
        messages: mergeChatMessages(state.messages, page.items),
        loading: false,
        clearError: true,
        canSend: page.canSend,
        enabled: page.enabled,
        status: page.status,
      );
      if (page.status != null && kTerminalRideStatuses.contains(page.status)) _timer?.cancel();
    } catch (e) {
      if (!mounted) return;
      // A failing background poll keeps what is shown; only an empty first load shows the error.
      state = state.copyWith(loading: false, error: state.messages.isEmpty ? e : null);
    } finally {
      _inFlight = false;
    }
  }

  /// Sends [text]; returns the failure to show, or null when sent.
  Future<Object?> send(String text) async {
    final body = text.trim();
    if (body.isEmpty || state.sending || !state.canSend) return null;
    state = state.copyWith(sending: true);
    try {
      final msg = await _repo.send(rideId, body);
      if (!mounted) return null;
      state = state.copyWith(messages: mergeChatMessages(state.messages, [msg]), sending: false);
      return null;
    } catch (e) {
      if (!mounted) return e;
      state = state.copyWith(sending: false);
      // Closed / switched off meanwhile: re-read so the input locks with the right notice.
      unawaited(_poll(full: true));
      return e;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
