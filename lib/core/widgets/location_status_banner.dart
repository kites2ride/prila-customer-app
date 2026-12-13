import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:customer/services/location_status_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Flat, non-blocking "location is off / permission off" strip. Renders nothing when all is well.
/// Tapping it is the only thing that can open Settings or a permission prompt.
class LocationStatusBanner extends ConsumerWidget {
  const LocationStatusBanner({super.key, this.margin = EdgeInsets.zero});
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issue = ref.watch(locationStatusProvider.select((s) => s.issue));
    if (issue == LocationIssue.none) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = issue == LocationIssue.serviceOff ? l10n.locationGpsOffBanner : l10n.locationPermissionBanner;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(PrilaRadius.card),
      side: BorderSide(color: c.warnAccent),
    );
    return Padding(
      padding: margin,
      child: Semantics(
        button: true,
        label: text,
        excludeSemantics: true,
        child: Material(
          color: c.warnSoft,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: PrilaPressable(
            onTap: () {
              if (!context.mounted) return;
              ref.read(locationStatusProvider.notifier).onBannerTap();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.sm),
                child: Row(
                  children: [
                    Icon(LucideIcons.locateOff, color: c.warnAccent, size: 18),
                    const SizedBox(width: PrilaSpace.sm),
                    Expanded(
                      child: Text(
                        text,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: c.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
