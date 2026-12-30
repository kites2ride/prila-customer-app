import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/l10n/app_localizations.dart';

/// On a maintenance / forced-update page: "Back to your ride" while the rider has a live ride, so
/// tracking and SOS stay reachable (the gates exempt `/ride/:id`, see `gateRedirect`). Shows nothing
/// otherwise. A cold start lands on the gate before Home ever asked the server, so the live ride is
/// looked up once here (signed-in riders only).
class BackToRideButton extends ConsumerStatefulWidget {
  const BackToRideButton({super.key});

  @override
  ConsumerState<BackToRideButton> createState() => _BackToRideButtonState();
}

class _BackToRideButtonState extends ConsumerState<BackToRideButton> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_lookUp);
  }

  Future<void> _lookUp() async {
    if (!mounted || isLiveRide(ref.read(rideSessionProvider).valueOrNull)) return;
    if (!await ref.read(authRepositoryProvider).hasSession()) return;
    if (!mounted) return;
    await ref.read(rideSessionProvider.notifier).refreshActive();
  }

  @override
  Widget build(BuildContext context) {
    final ride = ref.watch(rideSessionProvider).valueOrNull;
    final id = ride?['id'];
    if (!isLiveRide(ride) || id is! String) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: PrilaButton(
        key: const Key('gate_back_to_ride'),
        kind: PrilaButtonKind.secondary,
        icon: LucideIcons.navigation,
        label: AppLocalizations.of(context).gateBackToRide,
        onPressed: () => context.go('/ride/$id'),
      ),
    );
  }
}
