import 'package:flutter/material.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// Flat card: white surface + 1px hairline border, radius 16. No shadow (shadows are only for
/// widgets floating over the map). Set [filled] for a grey grouped box (fare breakdown etc.).
class PrilaCard extends StatelessWidget {
  const PrilaCard({super.key, required this.child, this.padding, this.onTap, this.filled = false});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final radius = BorderRadius.circular(PrilaRadius.card);
    return Material(
      color: filled ? c.bgSecondary : c.bgPrimary,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: c.borderDefault),
          ),
          child: Padding(
            padding: padding ?? const EdgeInsets.all(PrilaSpace.lg),
            child: child,
          ),
        ),
      ),
    );
  }
}
