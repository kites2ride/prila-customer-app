/// One in-ride chat message (`senderRole` is `rider` or `pilot`).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderRole,
    required this.body,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String senderRole;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  /// Null when the payload is missing a required field.
  static ChatMessage? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final role = json['senderRole']?.toString();
    final body = json['body']?.toString();
    final at = DateTime.tryParse('${json['createdAt']}');
    if (id == null || id.isEmpty || role == null || body == null || at == null) return null;
    return ChatMessage(
      id: id,
      senderRole: role,
      body: body,
      createdAt: at,
      readAt: DateTime.tryParse('${json['readAt']}'),
    );
  }
}

/// Statuses in which the server accepts new messages (mirror of the backend's CHAT_SEND_STATUSES).
const kChatOpenStatuses = {'pilot_assigned', 'pilot_arriving', 'pilot_arrived'};

/// Adds [incoming] to [current] by id (a poll and a just-sent message may overlap), oldest first.
List<ChatMessage> mergeChatMessages(List<ChatMessage> current, List<ChatMessage> incoming) {
  if (incoming.isEmpty) return current;
  final byId = {for (final m in current) m.id: m};
  for (final m in incoming) {
    byId[m.id] = m;
  }
  final out = byId.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return out;
}
