import 'dart:async';

import 'package:flutter/material.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// 5px rounded track with a wider brand bar that sweeps smoothly across it.
/// Static (partly filled) under reduce-motion, so nothing animates forever for those riders.
class PrilaSweepBar extends StatefulWidget {
  const PrilaSweepBar({super.key, this.height = 5});
  final double height;

  @override
  State<PrilaSweepBar> createState() => _PrilaSweepBarState();
}

class _PrilaSweepBarState extends State<PrilaSweepBar>
    with SingleTickerProviderStateMixin {
  static const _barFraction = 0.42;
  AnimationController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (PrilaMotion.reduced(context)) {
      _c?.dispose();
      _c = null;
    } else {
      _c ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    final radius = BorderRadius.circular(PrilaRadius.pill);
    Widget bar(double w, double left) => Positioned(
      left: left,
      top: 0,
      bottom: 0,
      width: w,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.brandAccent,
          borderRadius: radius,
        ),
      ),
    );
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: radius,
          child: SizedBox(
            height: widget.height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.borderDefault,
                borderRadius: radius,
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final w = box.maxWidth * _barFraction;
                  final c = _c;
                  if (c == null) return Stack(children: [bar(w, 0)]);
                  return AnimatedBuilder(
                    animation: c,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(c.value);
                      return Stack(
                        children: [bar(w, -w + (box.maxWidth + w) * t)],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm status line that changes every [interval] (cross-fade, or an instant swap under reduce-motion).
class RotatingStatusText extends StatefulWidget {
  const RotatingStatusText({
    super.key,
    required this.messages,
    this.style,
    this.interval = const Duration(seconds: 4),
  });
  final List<String> messages;
  final TextStyle? style;
  final Duration interval;

  @override
  State<RotatingStatusText> createState() => _RotatingStatusTextState();
}

class _RotatingStatusTextState extends State<RotatingStatusText> {
  Timer? _timer;
  var _i = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    // Widget tests switch PrilaMotion off: no endless timer there.
    _timer = !PrilaMotion.enabled || widget.messages.length < 2
        ? null
        : Timer.periodic(widget.interval, (_) {
            if (mounted) setState(() => _i = (_i + 1) % widget.messages.length);
          });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.messages[_i % widget.messages.length];
    final text = Text(
      msg,
      key: ValueKey(msg),
      style: widget.style,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    if (PrilaMotion.reduced(context)) return text;
    return AnimatedSwitcher(duration: PrilaMotion.slow, child: text);
  }
}
