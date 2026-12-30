import 'package:customer/core/config/bootstrap_models.dart';

/// What the maintenance / forced-update gate decides for a location.
class GateDecision {
  /// Redirect to [location].
  const GateDecision.go(String this.location);

  /// On an active gate page: stay there and skip the onboarding / auth rules (they would bounce
  /// back and forth with the gate).
  const GateDecision.stay() : location = null;

  /// Where to go; null means stay on the current gate page.
  final String? location;
}

/// The live-trip screens: tracking (`/ride/:id`, which also hosts SOS and live-trip Help) and the
/// trip chat (`/ride/:id/chat`). Not `/ride/:id/rate`: rating is after the trip.
final _liveRideRoute = RegExp(r'^/ride/[^/]+(/chat)?$');

/// True when [loc] is a live-trip screen that the gates must never take away.
bool isLiveRideRoute(String loc) => _liveRideRoute.hasMatch(loc);

/// Maintenance and forced-update rules, run before every other redirect rule.
///
/// The server computes `update.mode` for the build the app sent, so `required` already means this
/// build is below the minimum. Returns null when no gate applies (continue with the normal rules).
/// Once bootstrap refreshes and a gate no longer applies, the gate page sends the rider back through
/// `/splash`, which picks the normal destination. Not `/home` directly: go_router runs the top-level
/// redirect only once per navigation, so a signed-out rider would land on Home without the auth rules.
///
/// Live-trip screens ([isLiveRideRoute]) are exempt: a rider mid-ride keeps tracking, SOS and chat
/// when maintenance or a forced update switches on. The gate page offers "Back to your ride" for a
/// rider who was elsewhere (or cold-started) during a live ride. The auth rules still run after.
GateDecision? gateRedirect({
  required String loc,
  required Uri uri,
  required BootstrapConfig? cfg,
}) {
  if (isLiveRideRoute(loc)) return null;
  final maintenance = cfg?.maintenanceEnabled == true;
  if (maintenance) {
    return loc == '/maintenance' ? const GateDecision.stay() : const GateDecision.go('/maintenance');
  }
  // Maintenance is over (config known): leave the maintenance page.
  if (loc == '/maintenance') {
    return cfg == null ? const GateDecision.stay() : const GateDecision.go('/splash');
  }

  final required = cfg?.updateMode == 'required';
  final onRequiredUpdate = loc == '/update' && uri.queryParameters['required'] == '1';
  if (required) {
    return onRequiredUpdate ? const GateDecision.stay() : const GateDecision.go('/update?required=1');
  }
  // The required update no longer applies (config known): leave the forced-update page.
  if (onRequiredUpdate && cfg != null) return const GateDecision.go('/splash');
  return null;
}
