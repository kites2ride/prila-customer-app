import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/storage/secure_store.dart';

/// Keeps this phone subscribed to exactly ONE city topic (the one the server sends in bootstrap,
/// e.g. `city_huzurabad_customer`). Every FCM call is non-fatal: offline or no Firebase never blocks
/// startup or logout, and because the "last subscribed" value is saved only after a successful
/// subscribe, a failure is simply retried on the next bootstrap.
final topicSubscriptionProvider = Provider<TopicSubscription>(
  (ref) => TopicSubscription(ref.watch(secureStoreProvider)),
);

class TopicSubscription {
  TopicSubscription(this._store);
  final SecureStore _store;

  static const storeKey = 'last_subscribed_topic';

  Future<String?> _last() async {
    final v = await _store.read(storeKey);
    return v == null || v.isEmpty ? null : v;
  }

  /// Subscribe to [topic] when allowed: Firebase ready, notification permission granted, signed in
  /// and not opted out ([optedOut]). Moves from an older topic first (city change). If permission is
  /// off or the user opted out, any previous subscription is removed instead.
  Future<void> sync(String? topic, {bool optedOut = false}) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      final session = await _store.read(SecureStore.accessTokenKey);
      final signedIn = session != null && session.isNotEmpty;

      if (!granted || optedOut || !signedIn) {
        await clear();
        return;
      }
      if (topic == null || topic.isEmpty) return;

      final last = await _last();
      if (last == topic) return;
      if (last != null) await FirebaseMessaging.instance.unsubscribeFromTopic(last);
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      // Only after a successful subscribe, so an offline attempt retries next time.
      await _store.write(storeKey, topic);
    } catch (e) {
      if (kDebugMode) debugPrint('Topic sync skipped: $e');
    }
  }

  /// Unsubscribe and forget (logout, notifications turned off). Never throws.
  Future<void> clear() async {
    try {
      final last = await _last();
      if (last == null) return;
      await FirebaseMessaging.instance.unsubscribeFromTopic(last);
      await _store.delete(storeKey);
    } catch (e) {
      if (kDebugMode) debugPrint('Topic clear skipped: $e');
    }
  }
}
