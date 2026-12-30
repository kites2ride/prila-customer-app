import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/widgets/prila_logo.dart';

/// Outlined (inactive) / filled (active) icon pair per tab: Home, Rides, Wallet, Account.
const _tabIcons = <({IconData outlined, IconData filled})>[
  (outlined: CupertinoIcons.house, filled: CupertinoIcons.house_fill),
  (outlined: CupertinoIcons.doc_text, filled: CupertinoIcons.doc_text_fill),
  (outlined: CupertinoIcons.creditcard, filled: CupertinoIcons.creditcard_fill),
  (outlined: CupertinoIcons.person, filled: CupertinoIcons.person_fill),
];

/// Phones: floating frosted-glass capsule (66px, fully round) hovering above the bottom edge.
/// Every tab stacks icon over label; the active tab gets a soft inner pill. Theme-adaptive
/// (no brand colour). The Scaffold must use `extendBody: true`, and scrollable bodies add
/// `context.navBottomSpace` so nothing hides behind the bar.
class PrilaBottomNav extends StatelessWidget {
  const PrilaBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.labels,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xFF141414).withValues(alpha: 0.82) : Colors.white.withValues(alpha: 0.84);
    final rim = dark ? Colors.white.withValues(alpha: 0.16) : Colors.black.withValues(alpha: 0.08);
    final shadow = BoxShadow(
      color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
      blurRadius: dark ? 24 : 20,
      offset: const Offset(0, 8),
    );
    final radius = BorderRadius.circular(33);
    return SafeArea(
      top: false,
      child: Container(
        height: 66,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        decoration: BoxDecoration(borderRadius: radius, boxShadow: [shadow]),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: fill,
                borderRadius: radius,
                border: Border.all(color: rim),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: _tabIcons[i],
                        label: labels[i],
                        selected: i == index,
                        dark: dark,
                        onTap: () {
                          if (i != index) HapticFeedback.selectionClick();
                          onChanged(i);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.dark, required this.onTap});
  final ({IconData outlined, IconData filled}) icon;
  final String label;
  final bool selected;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = dark ? const Color(0xFFFFFFFF) : const Color(0xFF0F172A);
    final inactiveColor = dark ? const Color(0xFF9CA3AF) : const Color(0xFF64748B);
    final pillFill = selected ? (dark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.07)) : Colors.transparent;
    final color = selected ? activeColor : inactiveColor;
    final text = Theme.of(context).textTheme.labelSmall;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            // Active pill: crisp fill change in step with the tab fade-through (instant with reduce-motion).
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.tab),
              curve: AppMotion.curve,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              decoration: BoxDecoration(color: pillFill, borderRadius: BorderRadius.circular(26)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(selected ? icon.filled : icon.outlined, size: 22, color: color),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    style: text?.copyWith(fontSize: 11, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tablets / landscape / large screens: side rail with the brand mark on top.
class PrilaNavRail extends StatelessWidget {
  const PrilaNavRail({
    super.key,
    required this.index,
    required this.onChanged,
    required this.labels,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<String> labels;

  static const _railIcons = [LucideIcons.house, LucideIcons.receiptText, LucideIcons.wallet, LucideIcons.user];

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        border: Border(right: BorderSide(color: c.borderNav)),
      ),
      child: SafeArea(
        right: false,
        child: NavigationRail(
          selectedIndex: index,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            onChanged(i);
          },
          labelType: NavigationRailLabelType.all,
          minWidth: 88,
          groupAlignment: -0.6,
          leading: const Padding(
            padding: EdgeInsets.symmetric(vertical: PrilaSpace.lg),
            child: PrilaLogo.mark(size: 40),
          ),
          destinations: [
            for (var i = 0; i < labels.length; i++)
              NavigationRailDestination(icon: Icon(_railIcons[i]), label: Text(labels[i])),
          ],
        ),
      ),
    );
  }
}
