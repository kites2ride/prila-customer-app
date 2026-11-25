import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_card.dart';

/// Friendly "we're not here yet" card (not an error screen).
/// [message] comes from the server (`zones.*Message` config) so ops can change it.
class OutOfServiceState extends StatelessWidget {
  const OutOfServiceState({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  /// Server error code for this state.
  static const code = 'OUT_OF_SERVICE_AREA';

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return PrilaCard(
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: c.bgSecondary, shape: BoxShape.circle),
            child: Icon(LucideIcons.mapPinOff, size: 28, color: c.textSecondary),
          ),
          const SizedBox(height: PrilaSpace.md),
          Text(title, textAlign: TextAlign.center, style: text.titleMedium),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: PrilaSpace.sm),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
