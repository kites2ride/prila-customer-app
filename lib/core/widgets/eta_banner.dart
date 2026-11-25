import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';

class EtaBanner extends StatelessWidget {
  const EtaBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PrilaRadius.button),
        color: c.bgSecondary,
        border: Border.all(color: c.borderDefault),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.clock, color: c.textPrimary, size: 20),
          const SizedBox(width: PrilaSpace.md),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleSmall)),
        ],
      ),
    );
  }
}
