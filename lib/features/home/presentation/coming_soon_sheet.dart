import 'package:flutter/material.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Bottom sheet shown when a rider taps a Coming Soon service. [message] is the admin's text;
/// empty falls back to the app's default line.
Future<void> showComingSoonSheet(
  BuildContext context, {
  required String type,
  required String name,
  required String message,
}) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppTransitions.sheetStyle(context),
    useSafeArea: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PrilaRadius.sheet),
      ),
    ),
    builder: (_) => _ComingSoonSheet(type: type, name: name, message: message),
  );
}

class _ComingSoonSheet extends StatelessWidget {
  const _ComingSoonSheet({
    required this.type,
    required this.name,
    required this.message,
  });
  final String type;
  final String name;
  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final body = message.trim().isEmpty
        ? l10n.comingSoonDefaultMessage
        : message.trim();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          PrilaSpace.xxl,
          PrilaSpace.xl,
          PrilaSpace.xxl,
          PrilaSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: 0.72,
              child: PrilaVehicleIcon.fromString(
                type,
                boxSize: 64,
                iconSize: 44,
              ),
            ),
            const SizedBox(height: PrilaSpace.lg),
            Text(
              name,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: PrilaSpace.sm),
            ComingSoonPill(label: l10n.comingSoonBadge),
            const SizedBox(height: PrilaSpace.md),
            Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: PrilaSpace.xxl),
            PrilaButton(
              label: l10n.gotIt,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Flat amber "Coming Soon" tag (light: #FEF3C7 / #B45309, dark: amber tint / #FBBF24 via tokens).
class ComingSoonPill extends StatelessWidget {
  const ComingSoonPill({
    super.key,
    required this.label,
    this.radius = PrilaRadius.pill,
    this.vertical = 3,
    this.fontSize = 11,
  });
  final String label;
  final double radius;
  final double vertical;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: vertical),
      decoration: BoxDecoration(
        color: c.warnSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        style: text.labelSmall?.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: c.warnAccent,
        ),
      ),
    );
  }
}
