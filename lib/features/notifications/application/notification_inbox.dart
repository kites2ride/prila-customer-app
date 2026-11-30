import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/features/push/data/devices_repository.dart';

/// Unread count for the Home bell dot. Never throws (a failed fetch just shows no dot).
final unreadNotificationsProvider = FutureProvider.autoDispose<int>((ref) async {
  try {
    return (await ref.watch(devicesRepositoryProvider).inbox()).unread;
  } catch (_) {
    return 0;
  }
});

/// Inbox page for a category filter (null = All).
final inboxProvider = FutureProvider.autoDispose
    .family<({List<Map<String, dynamic>> items, int unread}), String?>(
      (ref, category) => ref.watch(devicesRepositoryProvider).inbox(category: category),
    );

const _promoKey = 'prila_promo_opt_in';

/// "Offers & Promos" switch. Saved on this phone and on the server (campaigns skip opted-out users).
Future<bool> loadPromoOptIn() async {
  try {
    return (await SharedPreferences.getInstance()).getBool(_promoKey) ?? true;
  } catch (_) {
    return true;
  }
}

Future<void> savePromoOptIn(bool v) async {
  try {
    await (await SharedPreferences.getInstance()).setBool(_promoKey, v);
  } catch (_) {}
}
