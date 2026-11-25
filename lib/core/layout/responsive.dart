import 'package:flutter/material.dart';

/// Width breakpoints (logical px) used across the app.
/// compact: phones · medium: large phones / small tablets · expanded: tablets, landscape, desktop.
abstract final class PrilaBreakpoints {
  static const double medium = 600;
  static const double expanded = 900;

  /// Max width of a single readable column (forms, lists, sheets).
  static const double column = 560;

  /// Max width of the whole content area on very large screens.
  static const double content = 1100;
}

extension PrilaResponsiveX on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  bool get isMediumUp => screenWidth >= PrilaBreakpoints.medium;
  bool get isExpanded => screenWidth >= PrilaBreakpoints.expanded;

  /// Bottom padding for scrollable tab bodies: room for the floating capsule nav on phones
  /// (110px), normal padding when the side rail is used instead (tablets).
  double get navBottomSpace => isExpanded ? 24 : 110;
}

/// Centres [child] and caps its width so content never stretches edge-to-edge on tablets.
class PrilaMaxWidth extends StatelessWidget {
  const PrilaMaxWidth({
    super.key,
    required this.child,
    this.maxWidth = PrilaBreakpoints.column,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double maxWidth;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Safe layout for form-like screens (login, OTP, permissions, rating).
///
/// Content scrolls (no overflow on small phones, landscape or with the keyboard open);
/// the optional [bottom] action area stays pinned under it; width is capped on tablets.
class PrilaFormLayout extends StatelessWidget {
  const PrilaFormLayout({
    super.key,
    required this.children,
    this.bottom,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final List<Widget> children;
  final Widget? bottom;
  final EdgeInsets padding;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PrilaMaxWidth(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(padding.left, padding.top, padding.right, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: crossAxisAlignment,
                    children: children,
                  ),
                ),
              ),
            ),
            if (bottom != null)
              Padding(
                padding: EdgeInsets.fromLTRB(padding.left, 8, padding.right, padding.bottom),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}
