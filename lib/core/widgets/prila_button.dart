import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:customer/core/motion/prila_motion.dart';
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    // A disabled button must still read as a button on the dark canvas (bgSecondary alone vanishes there).
    final disabledBg = dark ? c.borderDefault : c.bgSecondary;
    final disabledFg = dark ? c.textMuted : c.textDisabled;
    final (bg, fg, border) = switch (kind) {
      PrilaButtonKind.primary => (
        onPressed == null ? disabledBg : c.brandDark,
        onPressed == null ? disabledFg : c.textOnDark,
        null as Color?,
      ),
      PrilaButtonKind.secondary => (
        c.bgPrimary,
        onPressed == null ? c.textDisabled : c.textPrimary,
        c.borderStrong,
      ),
      // Soft red + a red outline when it can be pressed; neutral when it can't (e.g. no cancel reason picked
      // yet), so "enabled" and "disabled" never look alike.
      PrilaButtonKind.destructive =>
        onPressed == null && !loading
            ? (disabledBg, disabledFg, null as Color?)
            : (c.dropRedSoft, c.dropRed, c.dropRed),
    };
    final reduced = PrilaMotion.reduced(context);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: PrilaPressScale(
        enabled: enabled,
        // Enabled <-> disabled colours ease over 180 ms, so a button that toggles often (the pin picker's
        // Confirm while the map is dragged) never flickers. Reduce-motion: instant.
        child: TweenAnimationBuilder<_ButtonPalette>(
          tween: _ButtonPaletteTween(end: _ButtonPalette(bg, fg, border)),
          duration: reduced ? Duration.zero : PrilaMotion.fast,
          curve: PrilaMotion.curve,
          builder: (context, p, _) => Material(
            color: p.bg,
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
                  border: p.border == null
                      ? null
                      : Border.all(color: p.border!, width: 1.2),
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
                      child: reduced
                          ? _content(context, p.fg)
                          // Label <-> spinner cross-fade when `loading` toggles.
                          : AnimatedSwitcher(
                              duration: PrilaMotion.fast,
                              switchInCurve: PrilaMotion.curve,
                              switchOutCurve: PrilaMotion.curve,
                              child: _content(context, p.fg),
                            ),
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

  Widget _content(BuildContext context, Color fg) => loading
      ? SizedBox(
          key: const ValueKey('prila-button-spinner'),
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
        )
      : Row(
          key: const ValueKey('prila-button-label'),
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
        );
}

/// Background, label and (optional) outline colours of a [PrilaButton], lerped together.
@immutable
class _ButtonPalette {
  const _ButtonPalette(this.bg, this.fg, this.border);
  final Color bg;
  final Color fg;
  final Color? border;

  @override
  bool operator ==(Object other) =>
      other is _ButtonPalette &&
      other.bg == bg &&
      other.fg == fg &&
      other.border == border;

  @override
  int get hashCode => Object.hash(bg, fg, border);
}

class _ButtonPaletteTween extends Tween<_ButtonPalette> {
  _ButtonPaletteTween({super.end});

  @override
  _ButtonPalette lerp(double t) {
    final a = begin ?? end!;
    final b = end!;
    if (t >= 1) return b;
    if (t <= 0) return a;
    final Color? border = a.border == null && b.border == null
        ? null
        : Color.lerp(
            a.border ?? b.border!.withValues(alpha: 0),
            b.border ?? a.border!.withValues(alpha: 0),
            t,
          );
    return _ButtonPalette(
      Color.lerp(a.bg, b.bg, t)!,
      Color.lerp(a.fg, b.fg, t)!,
      border,
    );
  }
}
