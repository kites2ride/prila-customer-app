import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Back arrow + bold title + optional top-right pill, shared by Settings / FAQs / Tickets.
class SupportAppBar extends StatelessWidget {
  const SupportAppBar({super.key, required this.title, this.pill});
  final String title;
  final Widget? pill;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const Icon(LucideIcons.arrowLeft),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: PrilaSpace.xs),
      Expanded(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontSize: 22, fontWeight: FontWeight.w700),
        ),
      ),
      ?pill,
    ],
  );
}

/// 1dp-bordered pill action ("? Help", "Tickets").
class OutlinePill extends StatelessWidget {
  const OutlinePill({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
  });
  final String label;

  /// Paints the card surface behind the pill (for use over a tinted banner).
  final bool filled;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: filled ? c.bgPrimary : null,
            borderRadius: BorderRadius.circular(PrilaRadius.pill),
            border: Border.all(color: c.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: c.textPrimary),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: c.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Flat 1dp-bordered surface with optional inset dividers between [children].
class FlatCard extends StatelessWidget {
  const FlatCard({
    super.key,
    required this.children,
    this.dividerIndent = 58,
    this.padding,
  });
  final List<Widget> children;
  final double dividerIndent;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: dividerIndent,
                endIndent: PrilaSpace.lg,
                color: c.dividerSoft,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.upper = true});
  final String label;
  final bool upper;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      upper ? label.toUpperCase() : label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: context.prilaColors.textMuted,
      ),
    ),
  );
}

/// Tappable row: leading icon, title, optional subtitle, chevron. >= 56dp tall.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.color,
    this.loading = false,
  });
  final IconData icon;
  final String title;
  final String? subtitle;

  /// Null disables the row (e.g. while its action is already running).
  final VoidCallback? onTap;

  /// Shows a small spinner in place of the chevron and ignores taps.
  final bool loading;

  /// Overrides icon + title colour (Delete Account uses the theme error colour).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final enabled = onTap != null && !loading;
    final fg = enabled ? (color ?? c.textPrimary) : c.textDisabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: title,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PrilaSpace.lg,
              vertical: PrilaSpace.md,
            ),
            child: Row(
              children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(width: PrilaSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: PrilaSpace.sm),
                if (loading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: c.textMuted),
                  )
                else
                  Icon(LucideIcons.chevronRight, size: 18, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 1dp-bordered "Ride ID" chip shown at the top of help opened for a ride. Shows the last 8 characters.
class RideContextPill extends StatelessWidget {
  const RideContextPill({super.key, required this.rideId});
  final String rideId;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final short =
        (rideId.length > 8 ? rideId.substring(rideId.length - 8) : rideId)
            .toUpperCase();
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: PrilaSpace.md,
          vertical: PrilaSpace.sm,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PrilaRadius.pill),
          border: Border.all(color: c.borderDefault),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.receipt, size: 16, color: c.textMuted),
            const SizedBox(width: PrilaSpace.sm),
            Text(
              AppLocalizations.of(context).helpRideIdLabel,
              style: text.labelMedium?.copyWith(color: c.textMuted),
            ),
            const SizedBox(width: PrilaSpace.sm),
            Text(
              short,
              style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
