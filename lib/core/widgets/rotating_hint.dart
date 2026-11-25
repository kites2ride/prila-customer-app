import 'dart:async';

import 'package:flutter/material.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// Placeholder inside the search bar that slides through suggestions every 2.6s:
/// "Where to?" (dark, w600) then the hints (slate, w500). Incoming text rises from below with a
/// fade; outgoing text rises out and fades. Static when the OS asks to reduce motion.
class RotatingHint extends StatefulWidget {
  const RotatingHint({required this.first, required this.hints});
  final String first;
  final List<String> hints;

  @override
  State<RotatingHint> createState() => _RotatingHintState();
}

class _RotatingHintState extends State<RotatingHint> {
  Timer? _timer;
  var _i = 0;

  List<String> get _all => [widget.first, ...widget.hints];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (!mounted || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) return;
      setState(() => _i = (_i + 1) % _all.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final base = Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 15);
    final all = _all;
    final i = _i % all.length;
    final current = ValueKey<int>(i);
    final style = i == 0 ? base?.copyWith(fontWeight: FontWeight.w600, color: c.textPrimary) : base?.copyWith(fontWeight: FontWeight.w500, color: c.textSecondary);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.centerLeft,
          children: [...previous, ?current],
        ),
        transitionBuilder: (child, animation) {
          final incoming = child.key == current;
          final slide = Tween<Offset>(
            begin: incoming ? const Offset(0, 0.8) : const Offset(0, -0.8),
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(opacity: animation, child: SlideTransition(position: slide, child: child));
        },
        child: Align(
          key: current,
          alignment: Alignment.centerLeft,
          child: Text(all[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
        ),
      ),
    );
  }
}
