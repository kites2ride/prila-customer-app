import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/l10n/app_localizations.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon = LucideIcons.inbox,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PrilaSpace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: c.bgSecondary, shape: BoxShape.circle),
              child: Icon(icon, size: 30, color: c.textSecondary),
            ),
            const SizedBox(height: PrilaSpace.lg),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: PrilaSpace.xl),
              PrilaButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PrilaSpace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.wifiOff, size: 36, color: c.dropRed),
            const SizedBox(height: PrilaSpace.md),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            if (onRetry != null) ...[
              const SizedBox(height: PrilaSpace.lg),
              PrilaButton(label: AppLocalizations.of(context).retry, onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pulsing skeleton block (colour pulses between two greys — no gradient, no spinner).
/// Use it where a fare, route or list is loading.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.height = 16, this.width, this.radius = 8});
  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return _Pulse(
      builder: (color) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.builder});
  final Widget Function(Color color) builder;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => widget.builder(
        disable ? c.shimmerBase : Color.lerp(c.shimmerBase, c.shimmerHighlight, Curves.easeInOut.transform(_c.value))!,
      ),
    );
  }
}

/// Loading placeholder shaped like a ride-history row (vehicle tile, two text lines, fare).
class TripListSkeleton extends StatelessWidget {
  const TripListSkeleton({super.key, this.rows = 6});
  final int rows;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
        itemCount: rows,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.symmetric(vertical: PrilaSpace.md),
          child: Row(
            children: [
              const SkeletonBox(width: 52, height: 52, radius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FractionallySizedBox(widthFactor: 0.7 - (i % 3) * 0.1, child: const SkeletonBox(height: 14)),
                    const SizedBox(height: 8),
                    const FractionallySizedBox(widthFactor: 0.45, child: SkeletonBox(height: 11)),
                  ],
                ),
              ),
              const SizedBox(width: PrilaSpace.md),
              const SkeletonBox(width: 48, height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// Generic loading placeholder: one tall block then a few text lines.
class ShimmerLoader extends StatelessWidget {
  const ShimmerLoader({super.key, this.lines = 4});
  final int lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(PrilaSpace.xl),
      child: Column(
        children: [
          for (var i = 0; i < lines; i++) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: i == 0 ? 1 : (0.55 + (i % 3) * 0.12),
                child: SkeletonBox(height: i == 0 ? 72 : 18, radius: PrilaRadius.card),
              ),
            ),
            SizedBox(height: i == 0 ? PrilaSpace.lg : 10),
          ],
        ],
      ),
    );
  }
}
