import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.label,
    this.leading,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final String label;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return ListTile(
      onTap: onTap,
      leading: leading,
      title: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: danger ? c.dropRed : null)),
      trailing: trailing ?? Icon(LucideIcons.chevronRight, color: c.textMuted),
      minVerticalPadding: PrilaSpace.lg,
    );
  }
}
