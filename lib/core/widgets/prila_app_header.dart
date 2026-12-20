import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_logo.dart';

/// Home header: logo + bell on the first row, then a compact live-location block:
/// muted "Pickup from" label above a tappable single-line address with a map pin and chevron.
class PrilaAppHeader extends StatelessWidget {
  const PrilaAppHeader({
    super.key,
    required this.pickupLabel,
    required this.address,
    this.onAddressTap,
    this.onBell,
    this.bellBadge = false,
    this.trailing,
    this.loading = false,
    this.loadingLabel = '',
  });

  final String pickupLabel;
  final String address;
  final VoidCallback? onAddressTap;
  final VoidCallback? onBell;

  /// Unread notifications: a small accent dot on the bell.
  final bool bellBadge;
  final Widget? trailing;

  /// Locking the GPS fix: spinner + [loadingLabel] instead of the address.
  final bool loading;
  final String loadingLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const PrilaLogo.compact(height: 28),
            const Spacer(),
            if (onBell != null) _RoundAction(icon: LucideIcons.bell, onTap: onBell!, badge: bellBadge),
            ?trailing,
          ],
        ),
        const SizedBox(height: PrilaSpace.md),
        Text(pickupLabel, style: text.bodySmall),
        Semantics(
          button: onAddressTap != null,
          label: '$pickupLabel $address',
          excludeSemantics: true,
          child: InkWell(
            onTap: onAddressTap,
            borderRadius: BorderRadius.circular(PrilaRadius.chip),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  if (loading)
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: c.brandAccent),
                    )
                  else
                    Icon(LucideIcons.mapPin, size: 14, color: c.brandAccent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      loading ? loadingLabel : address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(LucideIcons.chevronDown, size: 18, color: c.textMuted),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.onTap, this.badge = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: c.bgPrimary,
          shape: CircleBorder(side: BorderSide(color: c.borderDefault)),
          child: IconButton(
            onPressed: onTap,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(icon, color: c.textPrimary, size: 22),
          ),
        ),
        if (badge)
          Positioned(
            top: 10,
            right: 11,
            child: IgnorePointer(
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: c.brandAccent,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.bgPrimary, width: 1.5),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
