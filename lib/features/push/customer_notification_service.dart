import 'dart:convert';


import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:customer/core/theme/prila_colors.dart' show kNotificationAccent;

/// Versioned Android channels (a channel's sound / importance is fixed once created, so a change
/// means a new id). Must match the channel ids the backend puts in its FCM payloads.
abstract final class CustomerChannels {
  static const rideUpdates = 'prila_ride_updates_v1';
  static const liveTrip = 'prila_live_trip_v1';
  static const chat = 'prila_chat_v1';
  static const offers = 'prila_offers_v1';
  static const safety = 'prila_safety_v1';
}

const _smallIcon = 'ic_stat_prila';
final _plugin = FlutterLocalNotificationsPlugin();
var _pluginReady = false;

/// Tapping a local notification while the app is running (foreground / background).
typedef NotificationTapHandler = void Function(Map<String, dynamic> data);

/// Creates the plugin + the five channels. Safe to call more than once and from the background
/// isolate (no UI needed).
Future<void> initCustomerNotifications({NotificationTapHandler? onTap}) async {
  if (!_pluginReady) {
    const android = AndroidInitializationSettings(_smallIcon);
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false, // permission is asked after login, never on the sign-in screen
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (r) {
        final data = _decodePayload(r.payload);
        if (data != null) onTap?.call(data);
      },
      onDidReceiveBackgroundNotificationResponse: customerNotificationTapBackground,
    );
    final impl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    for (final c in const [
      AndroidNotificationChannel(
        CustomerChannels.rideUpdates,
        'Ride Updates',
        description: 'Captain assigned, arrived, trip started and completed',
        importance: Importance.max,
      ),
      AndroidNotificationChannel(
        CustomerChannels.liveTrip,
        'Live Trip Progress',
        description: 'Silent ETA and progress while your trip is running',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
      ),
      AndroidNotificationChannel(
        CustomerChannels.chat,
        'Captain Messages',
        description: 'Messages from your Captain',
        importance: Importance.high,
      ),
      AndroidNotificationChannel(
        CustomerChannels.offers,
        'Offers & Promos',
        description: 'Wallet credits and offers',
      ),
      AndroidNotificationChannel(
        CustomerChannels.safety,
        'Safety & Account',
        description: 'Emergency alerts and account notices',
        importance: Importance.max,
      ),
    ]) {
      await impl?.createNotificationChannel(c);
    }
    _pluginReady = true;
  }
}

@pragma('vm:entry-point')
void customerNotificationTapBackground(NotificationResponse response) {
  // The app is opened by the tap; routing happens from getInitialMessage / the launch payload.
}

/// Top-level FCM background / terminated handler. Register in `main()` before `runApp`.
/// Notification messages are drawn by the OS; this only draws data-only messages.
@pragma('vm:entry-point')
Future<void> customerFirebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    if (message.notification != null) return; // the OS already shows it
    await initCustomerNotifications();
    await showCustomerNotification(message);
  } catch (e) {
    if (kDebugMode) debugPrint('[PUSH] background handler: $e');
  }
}

/// Event type → channel.
String customerChannelFor(String? type) {
  switch (type) {
    case 'CHAT_MESSAGE':
      return CustomerChannels.chat;
    case 'WALLET_CREDIT':
    case 'PROMO_UNLOCKED':
    case 'CAMPAIGN':
      return CustomerChannels.offers;
    case 'SOS_CONFIRMED':
      return CustomerChannels.safety;
    case 'RIDE_ETA_UPDATE':
    case 'RIDE_PROGRESS':
      return CustomerChannels.liveTrip;
    default:
      return CustomerChannels.rideUpdates;
  }
}

/// Smart foreground rule: the rider is already looking at this ride's live screen (it updates over
/// the 2 s refresh), so routine status banners would only repeat what they see. Chat and "arrived"
/// still show there; a chat message is not bannered while that ride's chat itself is open.
bool shouldSuppressForeground({
  required String? type,
  required String? rideId,
  required String currentPath,
}) {
  if (rideId == null || rideId.isEmpty) return false;
  if (type == 'CHAT_MESSAGE') return currentPath == '/ride/$rideId/chat';
  if (currentPath != '/ride/$rideId') return false;
  const routine = {'RIDE_ASSIGNED', 'RIDE_STARTED', 'RIDE_NEARBY', 'RIDE_ETA_UPDATE', 'RIDE_PROGRESS'};
  return routine.contains(type);
}

/// `prila://ride/<id>[/rate|/chat]`, `prila://wallet`, … → a go_router path. Null = open the inbox.
/// Tab links (`rides`, `wallet`, `offers` without coupons) return `/home`; [customerTabFromData] says which tab.
/// `offers` opens Coupons when [couponsEnabled].
String? customerRouteFromData(Map<String, dynamic> data, {bool couponsEnabled = false}) {
  final raw = data['deepLink']?.toString();
  final rideId = data['rideId']?.toString();
  final type = data['type']?.toString() ?? '';
  if (raw != null && raw.isNotEmpty) {
    final uri = Uri.tryParse(raw);
    if (uri != null) {
      final host = uri.host;
      final segs = uri.pathSegments;
      switch (host) {
        case 'ride':
          if (segs.isEmpty) break;
          if (segs.length > 1 && segs[1] == 'rate') return '/ride/${segs[0]}/rate';
          if (segs.length > 1 && segs[1] == 'chat') return '/ride/${segs[0]}/chat';
          return '/ride/${segs[0]}';
        case 'offers':
        case 'coupons':
          return couponsEnabled ? '/coupons' : '/home';
        case 'home':
        case 'rides':
        case 'wallet':
          return '/home';
        case 'notifications':
          return '/notifications';
        case 'student-verification':
          return '/student-verification';
      }
    }
  }
  // Admin announcement without a link: open Home.
  if (type == 'ADMIN_ANNOUNCEMENT') return '/home';
  if (rideId != null && rideId.isNotEmpty && type == 'CHAT_MESSAGE') return '/ride/$rideId/chat';
  if (rideId != null && rideId.isNotEmpty && (type.startsWith('RIDE_') || type.startsWith('PARCEL_'))) {
    return '/ride/$rideId';
  }
  return null;
}

/// The Home shell tab a push / inbox link targets (see `HomeTabs`), or null for none.
/// `prila://rides` → Rides (1), `prila://wallet` → Wallet (2), `prila://offers` → Wallet when coupons are off.
int? customerTabFromData(Map<String, dynamic> data, {bool couponsEnabled = false}) {
  final raw = data['deepLink']?.toString();
  if (raw == null || raw.isEmpty) return null;
  switch (Uri.tryParse(raw)?.host) {
    case 'rides':
      return 1;
    case 'wallet':
      return 2;
    case 'offers':
    case 'coupons':
      return couponsEnabled ? null : 2;
  }
  return null;
}

Map<String, dynamic>? _decodePayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final v = jsonDecode(payload);
    return v is Map ? v.cast<String, dynamic>() : null;
  } catch (_) {
    return null;
  }
}

/// Draws a local notification for a push (used for foreground messages and data-only pushes).
Future<void> showCustomerNotification(RemoteMessage message) async {
  final data = message.data;
  final title = (message.notification?.title ?? data['title']?.toString() ?? '').trim();
  final body = (message.notification?.body ?? data['body']?.toString() ?? '').trim();
  // A push with nothing to say (technical / data-only message, or an empty template) must never draw
  // a blank "Prila" notification. The inbox and the ride screen still update on their own.
  if (title.isEmpty && body.isEmpty) return;
  final type = data['type']?.toString();
  final channel = customerChannelFor(type);
  final live = channel == CustomerChannels.liveTrip;
  final rideId = data['rideId']?.toString();
  await _plugin.show(
    // A ride's live updates replace each other in the tray; everything else stacks.
    live && rideId != null ? rideId.hashCode : message.hashCode,
    title.isEmpty ? 'Prila' : title,
    body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        channel,
        _channelName(channel),
        icon: _smallIcon,
        color: kNotificationAccent,
        importance: live ? Importance.low : Importance.high,
        priority: live ? Priority.low : Priority.high,
        onlyAlertOnce: live,
        ongoing: live,
        groupKey: type == 'CHAT_MESSAGE' && rideId != null ? 'chat_$rideId' : null,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(),
    ),
    payload: jsonEncode(data),
  );
}

String _channelName(String id) => switch (id) {
  CustomerChannels.liveTrip => 'Live Trip Progress',
  CustomerChannels.chat => 'Captain Messages',
  CustomerChannels.offers => 'Offers & Promos',
  CustomerChannels.safety => 'Safety & Account',
  _ => 'Ride Updates',
};

/// The ride finished or was cancelled: clear its live-update notification.
Future<void> dismissRideLiveNotification(String rideId) => _plugin.cancel(rideId.hashCode);
