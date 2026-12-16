import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/slide_to_confirm.dart';
import 'package:customer/features/profile/application/profile_controller.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// The one SOS flow (Account tab and the live ride screen): a deliberate slide, because a pocket tap must
/// never alert support and the emergency contact. Pass [rideId] on a live trip so support sees which ride.
Future<void> confirmAndSendSos(
  BuildContext context,
  WidgetRef ref, {
  String? rideId,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final go = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.sosSheetTitle, style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.sosSheetBody, style: Theme.of(ctx).textTheme.bodyMedium),
            const SizedBox(height: 20),
            SlideToConfirm(
              danger: true,
              label: l10n.slideToSendSos,
              onConfirmed: () => Navigator.of(ctx).pop(true),
            ),
          ],
        ),
      ),
    ),
  );
  if (go != true) return;
  HapticFeedback.heavyImpact();
  final profile = ref.read(riderProfileProvider);
  try {
    await ref
        .read(devicesRepositoryProvider)
        .triggerSos(
          rideId: rideId,
          emergencyContactName: profile.emergencyName,
          emergencyContactPhone: profile.emergencyPhone,
        );
    messenger.showSnackBar(SnackBar(content: Text(l10n.sosSent)));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.toString())));
  }
}

/// Compact red-outlined SOS control (>= 48dp both ways). Flat, no gradient; red comes from the theme.
class SosButton extends StatelessWidget {
  const SosButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final label = AppLocalizations.of(context).sos;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: c.dropRedSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PrilaRadius.pill),
          side: BorderSide(color: c.dropRed, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.shieldAlert, size: 18, color: c.dropRed),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: c.dropRed),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
