import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/notifications/application/notification_inbox.dart';
import 'package:customer/features/push/customer_notification_service.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/features/notifications/application/notification_inbox.dart' show loadPromoOptIn;
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/features/profile/data/account_profile.dart' show accountProfileProvider;
import 'package:customer/features/push/topic_subscription.dart';
import 'package:customer/features/push/push_navigation.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/home/application/home_tab_request.dart';

var _listenersWired = false;

/// Optional FCM — no-ops when Firebase platform config files are missing.
///
/// Takes the app-lifetime [ProviderContainer], not a `WidgetRef`: the FCM listeners below
/// outlive the widget that triggers bootstrap, and a disposed `WidgetRef` throws on use.
Future<void> bootstrapPush(ProviderContainer ref) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
    await ref.read(devicesRepositoryProvider).syncPermissions(
          notificationPermission: granted ? 'granted' : 'denied',
        );
    if (!granted) {
      await ref.read(topicSubscriptionProvider).clear(); // permission off: leave the city topic
      return;
    }
    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return;
    final platform = Platform.isIOS ? 'ios' : 'android';
    String? version;
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
    final devices = ref.read(devicesRepositoryProvider);
    await devices.registerNotificationToken(token: token, platform: platform, appVersion: version);
    await syncCityTopic(ref);

    if (_listenersWired) return;
    _listenersWired = true;
    final router = ref.read(appRouterProvider);

    void open(Map<String, dynamic> data) {
      ref.invalidate(accountProfileProvider); // e.g. student approval: never show a stale status
      openCustomerPushTarget(
        data,
        couponsEnabled: ref.read(couponsEnabledProvider),
        go: router.go,
        push: router.push,
        selectTab: (i) => ref.read(homeTabRequestProvider.notifier).state = i,
        fallback: '/notifications',
      );
    }

    // A city change (new bootstrap) moves the subscription to the new topic.
    ref.listen(bootstrapProvider, (_, next) => syncCityTopic(ref));
    await initCustomerNotifications(onTap: open);
    messaging.onTokenRefresh.listen(
      (t) => devices.registerNotificationToken(token: t, platform: platform, appVersion: version),
    );
    // Foreground: FCM draws nothing itself, so show it - unless the rider is already on that ride.
    FirebaseMessaging.onMessage.listen((m) {
      ref.invalidate(unreadNotificationsProvider);
      ref.invalidate(accountProfileProvider); // student approved/rejected etc. changes the profile
      final path = router.routerDelegate.currentConfiguration.uri.path;
      if (shouldSuppressForeground(
        type: m.data['type']?.toString(),
        rideId: m.data['rideId']?.toString(),
        currentPath: path,
      )) {
        return;
      }
      showCustomerNotification(m);
    });
    FirebaseMessaging.onMessageOpenedApp.listen((m) => open(m.data));
    final initial = await messaging.getInitialMessage(); // tapped while the app was closed
    if (initial != null) open(initial.data);
  } catch (e) {
    if (kDebugMode) {
      debugPrint('FCM skipped (add google-services / plist later): $e');
    }
  }
}

/// Subscribes to the city topic from bootstrap, unless the rider turned offers / promos off.
/// City pushes are announcements, so they follow the promo opt-out.
Future<void> syncCityTopic(ProviderContainer ref) async {
  try {
    final topic = ref.read(bootstrapProvider).valueOrNull?.cityTopic; // null while loading: the listener re-syncs
    final promo = await loadPromoOptIn();
    await ref.read(topicSubscriptionProvider).sync(topic, optedOut: !promo);
  } catch (_) {
    // Offline or bootstrap not ready: the next bootstrap retries.
  }
}
