import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/features/safety/share_trip.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

Future<void> showLiveTripHelpSheet(
  BuildContext context, {
  required String rideId,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => LiveTripHelpSheet(rideId: rideId),
);

/// Compact help for a trip in progress: share the trip, call the helpline, call emergency services.
/// No articles; the rider is on the road. Emergency numbers come from bootstrap `support.sosNumbers`.
class LiveTripHelpSheet extends ConsumerWidget {
  const LiveTripHelpSheet({super.key, required this.rideId});
  final String rideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cfg =
        ref.watch(supportConfigProvider).valueOrNull ?? const SupportConfig();
    final sos = ref
        .watch(bootstrapProvider)
        .valueOrNull
        ?.sosNumbers
        .where((n) => n.trim().isNotEmpty)
        .firstOrNull;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              l10n.liveHelpTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          NavRow(
            icon: LucideIcons.share2,
            title: l10n.shareLiveTrip,
            onTap: () async {
              final navigator = Navigator.of(context);
              await shareLiveTrip(context, ref, rideId);
              if (navigator.mounted) navigator.pop();
            },
          ),
          NavRow(
            icon: LucideIcons.phone,
            title: l10n.callHelpline,
            onTap: () => dialSupport(context, cfg),
          ),
          if (sos != null)
            NavRow(
              icon: LucideIcons.shieldAlert,
              title: l10n.emergencyCall(sos),
              onTap: () => dialNumber(context, sos),
            ),
        ],
      ),
    );
  }
}
