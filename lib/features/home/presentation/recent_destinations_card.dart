import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/places/domain/place.dart';

/// Compact card under "Where to?": the rider's last (up to 2) destinations, one tap to book.
/// Renders nothing when [places] is empty (brand-new riders).
class RecentDestinationsCard extends StatelessWidget {
  const RecentDestinationsCard({
    super.key,
    required this.places,
    required this.onTap,
  });

  final List<PlacePoint> places;
  final ValueChanged<PlacePoint> onTap;

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(16);
    return Container(
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF161618) : Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: dark ? const Color(0xFF2C2C2E) : const Color(0xFFE2E8F0),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < places.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: dark
                        ? const Color(0xFF262629)
                        : const Color(0xFFF1F5F9),
                  ),
                _Row(
                  place: places[i],
                  dark: dark,
                  onTap: () => onTap(places[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.place, required this.dark, required this.onTap});
  final PlacePoint place;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = formatDemoDestination(place);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${d.title}. ${d.subtitle}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              const _RecentBadge(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      d.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: dark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      d.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: dark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: dark ? const Color(0xFF6B7280) : const Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 42×42 flat circle with a clock: "a place you went before". High contrast, theme tokens only.
class _RecentBadge extends StatelessWidget {
  const _RecentBadge();

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: c.bgSecondary,
        shape: BoxShape.circle,
        border: Border.all(color: c.borderDefault),
      ),
      child: Icon(LucideIcons.clock, size: 20, color: c.textPrimary),
    );
  }
}
