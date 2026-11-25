import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/storage/secure_store.dart';

/// Parses the server's account-creation timestamp. Defensive: anything odd (not a string, unparseable,
/// before the app existed, or in the future) is "unknown" rather than a made-up date.
DateTime? parseMemberSince(Object? raw, {DateTime? now}) {
  if (raw is! String) return null;
  final d = DateTime.tryParse(raw)?.toLocal();
  if (d == null) return null;
  final limit = (now ?? DateTime.now()).add(const Duration(days: 1));
  if (d.year < 2020 || d.isAfter(limit)) return null;
  return d;
}

/// When this rider's account was created (profile → "Member since").
///
/// The server is the source of truth (`GET /rider/me`). The answer is cached on the device, so the
/// date still shows offline and the screen never flashes "Not set" on a slow network. It is cleared
/// on logout with the rest of the session ([SecureStore.clearSession]).
final memberSinceProvider = FutureProvider<DateTime?>((ref) async {
  final store = ref.read(secureStoreProvider);
  DateTime? cached;
  try {
    cached = parseMemberSince(await store.read(SecureStore.memberSinceKey));
  } catch (_) {
    cached = null;
  }
  try {
    final res = await ref
        .read(dioProvider)
        .get<Map<String, dynamic>>('/rider/me');
    final fresh = parseMemberSince(res.data?['createdAt']);
    if (fresh != null) {
      try {
        await store.write(
          SecureStore.memberSinceKey,
          fresh.toUtc().toIso8601String(),
        );
      } catch (_) {
        // cache is best-effort
      }
      return fresh;
    }
  } catch (_) {
    // offline / server hiccup: fall back to the cached date below
  }
  return cached;
});
