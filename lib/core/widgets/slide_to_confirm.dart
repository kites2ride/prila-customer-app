import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// "Slide to confirm" control for actions that must not fire from a stray tap (SOS, booking).
///
/// Flat: a pill track, a solid fill that follows the thumb, a round thumb. No gradients, no shadows.
/// Confirms when the thumb is released past [threshold] (a light tick marks the point); otherwise it
/// springs back, instantly with reduce-motion. Screen-reader users get a plain "double tap to confirm"
/// button, so the gesture is never the only way in.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.loading = false,
    this.danger = false,
    this.height = 52,
    this.threshold = 0.85,
    this.semanticsHint,
    this.resetOnConfirm = true,
  });

  final String label;

  /// null = disabled.
  final VoidCallback? onConfirmed;
  final bool loading;

  /// Red (SOS) instead of the brand colour.
  final bool danger;
  final double height;
  final double threshold;

  /// Read out by screen readers after [label]: what confirming does.
  final String? semanticsHint;

  /// false = the thumb stays at the end after confirming (the screen is about to close).
  final bool resetOnConfirm;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  double _drag = 0; // 0..1
  double _from = 0;
  var _dragging = false;

  @override
  void initState() {
    super.initState();
    _back.addListener(
      () => setState(
        () => _drag = _from * (1 - Curves.easeOut.transform(_back.value)),
      ),
    );
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  bool get _enabled => widget.onConfirmed != null && !widget.loading;

  void _update(double delta) {
    _back.stop();
    final next = (_drag + delta).clamp(0.0, 1.0);
    if (_drag < widget.threshold && next >= widget.threshold) {
      HapticFeedback.selectionClick(); // far enough: letting go now confirms
    }
    setState(() => _drag = next);
  }

  void _release({bool cancelled = false}) {
    _dragging = false;
    if (!cancelled && _drag >= widget.threshold && _enabled) {
      HapticFeedback.mediumImpact();
      widget.onConfirmed!();
      if (!widget.resetOnConfirm) {
        setState(() => _drag = 1);
        return;
      }
    }
    _from = _drag;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _drag = 0);
    } else {
      _back.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final h = widget.height;
    final thumb = h - 8;
    final accent = widget.danger ? c.dropRed : c.brandDark;

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      hint: widget.semanticsHint,
      onTap: _enabled ? widget.onConfirmed : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final travel = (box.maxWidth - thumb - 8).clamp(1.0, double.infinity);
          final x = 4 + travel * _drag;
          return GestureDetector(
            onHorizontalDragStart: _enabled
                ? (_) => setState(() => _dragging = true)
                : null,
            onHorizontalDragUpdate: _enabled
                ? (d) => _update(d.delta.dx / travel)
                : null,
            onHorizontalDragEnd: _enabled ? (_) => _release() : null,
            onHorizontalDragCancel: _enabled
                ? () => _release(cancelled: true)
                : null,
            child: Container(
              height: h,
              decoration: BoxDecoration(
                color: _enabled || widget.loading
                    ? c.bgSecondary
                    : c.bgSecondary.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(PrilaRadius.pill),
                border: Border.all(color: c.borderDefault),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  // Solid fill that follows the thumb.
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: x + thumb,
                    child: ColoredBox(
                      color: accent.withValues(
                        alpha: _dragging || _drag > 0 ? 0.14 : 0,
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: EdgeInsets.only(left: thumb + 12, right: 12), // clear of the thumb
                      child: Opacity(
                        opacity: (1 - _drag * 1.4).clamp(0.0, 1.0),
                        // Shrinks at large text sizes: what the slide does must never be cut off.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            style: text.titleSmall?.copyWith(
                              color: c.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                      child: widget.loading
                          ? Padding(
                              padding: const EdgeInsets.all(14),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: c.textOnDark,
                              ),
                            )
                          : Icon(
                              LucideIcons.chevronsRight,
                              size: 22,
                              color: c.textOnDark,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
