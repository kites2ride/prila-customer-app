import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:customer/core/config/service_config.dart';

/// Opens the destination search at once (no wait on Home) and checks, in parallel, that the
/// service is still bookable.
///
/// [fresh] re-reads the live config and returns the service as it stands now (null = hidden
/// meanwhile). If it turned Coming Soon or vanished while the search page is still the top screen,
/// that page is closed again; for a Coming Soon service [onComingSoon] then explains why. If the
/// rider already moved past the search page (or left it), nothing happens here: the booking
/// screens re-check the service on their own. [isActive] is false once Home is gone.
Future<void> openSearchThenVerify({
  required GoRouter router,
  required String location,
  required Future<HomeService?> Function() fresh,
  required bool Function() isActive,
  required void Function(HomeService service) onComingSoon,
}) async {
  var open = true;
  unawaited(router.push<Object?>(location).whenComplete(() => open = false));
  final service = await fresh();
  if (!isActive() || (service != null && !service.comingSoon)) return;
  final top = router.state.uri.path; // the top-most screen, pushed routes included
  if (!open || top != Uri.parse(location).path) return;
  router.pop();
  if (service != null) onComingSoon(service);
}
