import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/chat/domain/chat_message.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(ref.watch(dioProvider)),
);

/// One page of the ride conversation plus whether the rider may still send.
class ChatThread {
  const ChatThread({
    required this.items,
    required this.canSend,
    required this.enabled,
    this.status,
  });

  final List<ChatMessage> items;
  final bool canSend;
  final bool enabled;
  final String? status;
}

/// In-ride chat with the Captain: `GET/POST /rides/:id/messages`.
class ChatRepository {
  ChatRepository(this._dio);
  final Dio _dio;

  /// Messages after [after] (incremental poll), oldest first. Reading marks the Captain's messages read.
  Future<ChatThread> list(String rideId, {DateTime? after}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/rides/$rideId/messages',
        queryParameters: {if (after != null) 'after': after.toUtc().toIso8601String()},
      );
      final d = res.data ?? const {};
      return ChatThread(
        items: ((d['items'] as List?) ?? const [])
            .whereType<Map>()
            .map((m) => ChatMessage.fromJson(m.cast<String, dynamic>()))
            .whereType<ChatMessage>()
            .toList(),
        canSend: d['canSend'] == true,
        enabled: d['enabled'] == true,
        status: d['status'] as String?,
      );
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<ChatMessage> send(String rideId, String body) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/rides/$rideId/messages',
        data: {'body': body},
      );
      final msg = ChatMessage.fromJson(res.data ?? const {});
      if (msg == null) throw const ServerFailure('Message not sent');
      return msg;
    } catch (e) {
      throw mapDioError(e);
    }
  }
}
