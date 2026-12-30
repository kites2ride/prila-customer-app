import 'package:customer/features/push/customer_notification_service.dart';

/// Opens what a push / inbox item links to. `/home` (with an optional tab) always uses [go] so a tap
/// never stacks a second Home; the tab request is set after navigating so the shell switches to it.
/// Other screens are [push]ed on top. Returns false when there is nothing to open (and no [fallback]).
bool openCustomerPushTarget(
  Map<String, dynamic> data, {
  required bool couponsEnabled,
  required void Function(String path) go,
  required void Function(String path) push,
  required void Function(int tab) selectTab,
  String? fallback,
}) {
  final route = customerRouteFromData(data, couponsEnabled: couponsEnabled) ?? fallback;
  if (route == null) return false;
  if (route == '/home') {
    go('/home');
    final tab = customerTabFromData(data, couponsEnabled: couponsEnabled);
    if (tab != null) selectTab(tab);
  } else {
    push(route);
  }
  return true;
}
