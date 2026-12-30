import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/account/domain/account_deleted_info.dart';
import 'package:customer/features/support/domain/support_ticket.dart';

final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => SupportRepository(ref.watch(dioProvider)),
);

class SupportRepository {
  SupportRepository(this._dio);
  final Dio _dio;

  /// `GET /rider/support/tickets`.
  Future<List<SupportTicket>> listTickets() async {
    try {
      final res = await _dio.get<dynamic>('/rider/support/tickets');
      final d = res.data;
      final raw = d is List
          ? d
          : (d is Map ? (d['items'] ?? d['tickets'] ?? const []) : const []);
      return [
        for (final t in raw as List)
          SupportTicket.fromJson((t as Map).cast<String, dynamic>()),
      ];
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `POST /rider/support/tickets { category, subject, message, rideId? }`.
  Future<void> createTicket({
    required String category,
    required String subject,
    required String message,
    String? rideId,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/rider/support/tickets',
        data: {
          'category': category,
          'subject': subject,
          'message': message,
          'rideId': ?rideId,
        },
      );
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `DELETE /rider/account`. 409 `ACTIVE_RIDE_IN_PROGRESS` while a ride is live.
  /// Returns whether the one-time restore can still be requested (drives the post-delete popup).
  Future<AccountDeletedInfo> deleteAccount() async {
    try {
      final res = await _dio.delete<dynamic>('/rider/account');
      final d = res.data;
      return AccountDeletedInfo.fromJson(d is Map ? d.cast<String, dynamic>() : null);
    } catch (e) {
      throw mapDioError(e);
    }
  }
}

/// The rider's tickets, newest first from the server. Auto-disposed so the list is always fresh.
final supportTicketsProvider = FutureProvider.autoDispose<List<SupportTicket>>(
  (ref) => ref.watch(supportRepositoryProvider).listTickets(),
);
