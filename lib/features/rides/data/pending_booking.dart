import 'dart:convert';
import 'dart:math';

import 'package:customer/core/storage/secure_store.dart';

/// A booking request that was sent (or about to be) and has no answer yet. It is written BEFORE
/// `POST /rides` and removed once the server answers with a ride or a final error, so a retry, a
/// timeout or an app restart mid-request always reuses the exact same idempotency key.
class PendingBooking {
  const PendingBooking({
    required this.quoteId,
    required this.idempotencyKey,
    required this.createdAt,
  });

  final String quoteId;
  final String idempotencyKey;
  final DateTime createdAt;

  /// Quotes expire server-side; a record older than this can never be resolved by a retry.
  static const maxAge = Duration(minutes: 15);

  bool isFreshAt(DateTime now) => now.difference(createdAt) < maxAge;

  Map<String, dynamic> toJson() => {
    'quoteId': quoteId,
    'idempotencyKey': idempotencyKey,
    'createdAt': createdAt.toIso8601String(),
  };

  static PendingBooking? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return null;
      final q = m['quoteId'];
      final k = m['idempotencyKey'];
      final at = DateTime.tryParse('${m['createdAt']}');
      if (q is! String || k is! String || at == null) return null;
      return PendingBooking(quoteId: q, idempotencyKey: k, createdAt: at);
    } catch (_) {
      return null;
    }
  }

  static String newKey(String quoteId) {
    final r = Random.secure();
    final salt = List.generate(6, (_) => r.nextInt(36).toRadixString(36)).join();
    return 'book-$quoteId-$salt';
  }
}

/// Persists the in-flight booking in the secure store.
class PendingBookingStore {
  PendingBookingStore(this._store);
  final SecureStore _store;

  Future<PendingBooking?> load() async =>
      PendingBooking.tryParse(await _store.read(SecureStore.pendingBookingKey));

  Future<void> save(PendingBooking p) =>
      _store.write(SecureStore.pendingBookingKey, jsonEncode(p.toJson()));

  Future<void> clear() => _store.delete(SecureStore.pendingBookingKey);

  /// The key to send for [quoteId]: the stored one while it is still unresolved for the same quote,
  /// otherwise a fresh one (saved before returning).
  Future<PendingBooking> keyFor(String quoteId, {DateTime? now}) async {
    final at = now ?? DateTime.now();
    final cur = await load();
    if (cur != null && cur.quoteId == quoteId && cur.isFreshAt(at)) return cur;
    final next = PendingBooking(
      quoteId: quoteId,
      idempotencyKey: PendingBooking.newKey(quoteId),
      createdAt: at,
    );
    await save(next);
    return next;
  }
}
