import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';

class StatusChecklist extends StatelessWidget {
  const StatusChecklist({super.key, required this.steps, required this.activeIndex});

  final List<String> steps;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < activeIndex
                        ? c.pickupGreen
                        : i == activeIndex
                            ? c.brandAccent
                            : c.borderDefault,
                  ),
                  child: i < activeIndex ? Icon(LucideIcons.check, size: 14, color: c.textOnDark) : null,
                ),
                const SizedBox(width: PrilaSpace.md),
                Expanded(
                  child: Text(
                    steps[i],
                    style: i == activeIndex
                        ? text.titleSmall
                        : text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: i < activeIndex ? c.textSecondary : c.textMuted,
                          ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
