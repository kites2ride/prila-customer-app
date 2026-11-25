import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_brand.dart';

/// Home header: logo + bell on the first row, then a compact live-location block:
/// muted "Pickup from" label above a tappable single-line address with a map pin and chevron.
class PrilaAppHeader extends StatelessWidget {
  const PrilaAppHeader({
    super.key,
    required this.pickupLabel,
    required this.address,
    this.onAddressTap,
    this.onBell,
    this.trailing,
  });

  final String pickupLabel;
  final String address;
  final VoidCallback? onAddressTap;
  final VoidCallback? onBell;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const PrilaWordmark(height: 28),
            const Spacer(),
            if (onBell != null) _RoundAction(icon: LucideIcons.bell, onTap: onBell!),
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
                  Icon(LucideIcons.mapPin, size: 14, color: c.brandAccent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      address,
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
  const _RoundAction({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Material(
      color: c.bgPrimary,
      shape: CircleBorder(side: BorderSide(color: c.borderDefault)),
      child: IconButton(
        onPressed: onTap,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(icon, color: c.textPrimary, size: 22),
      ),
    );
  }
}
