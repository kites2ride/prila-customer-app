import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';

enum PrilaButtonKind {
  /// Solid brandDark, white label. The one main action per screen ("Book Ride", "Confirm Pickup").
  primary,

  /// White fill, 1.2px strong outline, dark label.
  secondary,

  /// Soft red fill, red label (cancel ride, delete). Never a solid red block.
  destructive,
}

/// The app's only button: full width, min height 54, radius 14, flat (no elevation, no gradient).
class PrilaButton extends StatelessWidget {
  const PrilaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.kind = PrilaButtonKind.primary,
    this.icon,
    this.pill = false,
    this.minHeight = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final PrilaButtonKind kind;
  final IconData? icon;

  /// Fully rounded ends (booking CTA). Default is the standard 14 radius.
  final bool pill;

  /// Smallest height; grows with large text. 54 by default (booking CTA uses 52).
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final enabled = onPressed != null && !loading;
    final (bg, fg, border) = switch (kind) {
      PrilaButtonKind.primary => (
        onPressed == null ? c.bgSecondary : c.brandDark,
        onPressed == null ? c.textDisabled : c.textOnDark,
        null as Color?,
      ),
      PrilaButtonKind.secondary => (
        c.bgPrimary,
        onPressed == null ? c.textDisabled : c.textPrimary,
        c.borderStrong,
      ),
      PrilaButtonKind.destructive => (c.dropRedSoft, c.dropRed, null as Color?),
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: PrilaPressScale(
        enabled: enabled,
        child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(
          pill ? PrilaRadius.pill : PrilaRadius.button,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(
            pill ? PrilaRadius.pill : PrilaRadius.button,
          ),
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                }
              : null,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(
                pill ? PrilaRadius.pill : PrilaRadius.button,
              ),
              border: border == null
                  ? null
                  : Border.all(color: border, width: 1.2),
            ),
            child: ConstrainedBox(
              // Grows with large text instead of clipping.
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PrilaSpace.xl,
                  vertical: PrilaSpace.md,
                ),
                child: Center(
                  child: loading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: fg,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              Icon(icon, size: 20, color: fg),
                              const SizedBox(width: PrilaSpace.sm),
                            ],
                            Flexible(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(color: fg),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}
