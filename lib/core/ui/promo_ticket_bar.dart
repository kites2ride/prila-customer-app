import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// Notched (48dp, so every tap target is full size) coupon ticket: semicircular cut-outs on the left and right edges, 1px hairline,
/// flat fill (no gradient). Light = white surface + a very soft shadow; dark = flat elevated surface. Body tap = [onTap]; the trailing ✕ = [onDismiss].
class PromoTicketBar extends StatelessWidget {
  const PromoTicketBar({
    super.key,
    required this.headline,
    required this.onTap,
    required this.onDismiss,
    required this.semanticsLabel,
    required this.dismissLabel,
    this.icon = LucideIcons.percent,
  });

  final String headline;
  final VoidCallback onTap;
  final VoidCallback onDismiss;
  final String semanticsLabel;
  final String dismissLabel;
  final IconData icon;

  // 48: the whole bar, body and the ✕ alike, is a 48dp tap target.
  static const double height = 48;
  static const double notchRadius = 3.5;
  static const double cornerRadius = 7;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? c.bgElevated : c.bgPrimary;
    final border = dark ? c.borderStrong : c.borderDefault;
    final fg = c.textPrimary;
    final fgMuted = c.textMuted;
    final accent = dark ? c.textPrimary : c.brandAccent;
    final label = Theme.of(context).textTheme.labelLarge!.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.15,
          color: fg,
        );
    final shape = _TicketBorder(notchRadius, cornerRadius);
    return CustomPaint(
      painter: _TicketPainter(shape, fill, border, shadow: dark ? null : c.brandDark.withValues(alpha: 0.16)),
      child: ClipPath(
        clipper: _TicketClipper(shape),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: height),
          child: IntrinsicWidth(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Semantics(
                    button: true,
                    label: semanticsLabel,
                    excludeSemantics: true,
                    child: PrilaPressable(
                      key: const ValueKey('promo-ticket-body'),
                      onTap: onTap,
                      // Full bar height (48): the ⓘ and the headline are one real tap target.
                      child: SizedBox(
                        height: height,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 11),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 14, color: accent),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(headline, maxLines: 1, overflow: TextOverflow.ellipsis, style: label),
                              ),
                              const SizedBox(width: 4),
                              Icon(LucideIcons.info, size: 12, color: fgMuted),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: dismissLabel,
                  excludeSemantics: true,
                  child: PrilaPressable(
                    key: const ValueKey('promo-ticket-dismiss'),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onDismiss();
                    },
                    child: SizedBox(
                      height: height,
                      child: Padding(
                        // 48dp wide x full bar height (48): a real tap target, not just the 13px glyph.
                        padding: const EdgeInsets.only(left: 17, right: 18),
                        child: Center(child: Icon(LucideIcons.x, size: 14, color: fgMuted)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded rectangle with a semicircular bite out of the middle of each side edge.
class _TicketBorder {
  const _TicketBorder(this.notch, this.radius);
  final double notch;
  final double radius;

  Path path(Size s) {
    final r = radius;
    final cy = s.height / 2;
    return Path()
      ..moveTo(r, 0)
      ..lineTo(s.width - r, 0)
      ..arcToPoint(Offset(s.width, r), radius: Radius.circular(r))
      ..lineTo(s.width, cy - notch)
      ..arcToPoint(Offset(s.width, cy + notch), radius: Radius.circular(notch), clockwise: false)
      ..lineTo(s.width, s.height - r)
      ..arcToPoint(Offset(s.width - r, s.height), radius: Radius.circular(r))
      ..lineTo(r, s.height)
      ..arcToPoint(Offset(0, s.height - r), radius: Radius.circular(r))
      ..lineTo(0, cy + notch)
      ..arcToPoint(Offset(0, cy - notch), radius: Radius.circular(notch), clockwise: false)
      ..lineTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: Radius.circular(r))
      ..close();
  }
}

class _TicketClipper extends CustomClipper<Path> {
  _TicketClipper(this.shape);
  final _TicketBorder shape;
  @override
  Path getClip(Size size) => shape.path(size);
  @override
  bool shouldReclip(_TicketClipper old) => false;
}

class _TicketPainter extends CustomPainter {
  _TicketPainter(this.shape, this.fill, this.border, {this.shadow});
  final _TicketBorder shape;
  final Color fill;
  final Color border;
  final Color? shadow; // light mode only: very soft ambient lift (token colour, never a raw hex)

  @override
  void paint(Canvas canvas, Size size) {
    final p = shape.path(size);
    if (shadow != null) canvas.drawShadow(p, shadow!, 2, false); // very soft ambient lift
    canvas.drawPath(p, Paint()..color = fill);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_TicketPainter old) => old.fill != fill || old.border != border || old.shadow != shadow;
}
