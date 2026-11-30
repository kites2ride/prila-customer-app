import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Gentle depth for a flat illustration: it sways a few degrees on its own and follows a finger drag
/// (perspective tilt, no shaders, no extra assets). Static when "reduce motion" is on.
class TiltIllustration extends StatefulWidget {
  const TiltIllustration({super.key, required this.child, this.maxDegrees = 7});
  final Widget child;
  final double maxDegrees;

  @override
  State<TiltIllustration> createState() => _TiltIllustrationState();
}

class _TiltIllustrationState extends State<TiltIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  Offset _touch = Offset.zero; // -1..1 on each axis while dragging
  var _touching = false;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.stop();
      _started = false;
    } else if (!_started) {
      _idle.repeat(reverse: true);
      _started = true;
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  void _update(Offset local, Size size) {
    setState(() {
      _touching = true;
      _touch = Offset(
        ((local.dx / size.width) * 2 - 1).clamp(-1.0, 1.0),
        ((local.dy / size.height) * 2 - 1).clamp(-1.0, 1.0),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final max = widget.maxDegrees * math.pi / 180;
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(
          box.maxWidth.isFinite ? box.maxWidth : 200,
          box.maxHeight.isFinite ? box.maxHeight : 100,
        );
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanUpdate: (d) => _update(d.localPosition, size),
          onPanEnd: (_) => setState(() => _touching = false),
          onPanCancel: () => setState(() => _touching = false),
          child: AnimatedBuilder(
            animation: _idle,
            builder: (context, child) {
              final sway = _idle.value * 2 - 1; // -1..1
              final ry = _touching ? _touch.dx * max : sway * max * 0.6;
              final rx = _touching ? -_touch.dy * max : 0.0;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateX(rx)
                  ..rotateY(ry),
                child: child,
              );
            },
            child: widget.child,
          ),
        );
      },
    );
  }
}
