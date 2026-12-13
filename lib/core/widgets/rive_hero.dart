import 'package:flutter/widgets.dart';
import 'package:rive/rive.dart';
import 'package:customer/core/motion/prila_motion.dart';

/// A Rive hero animation that can never break a screen. It shows [fallback] (our normal Flutter widget)
/// while loading, when Rive is not initialised, when reduce-motion is on, or if the `.riv` file is
/// missing or fails to load. Drop the file at [asset] to switch the hero on; no code change needed.
class RiveHero extends StatefulWidget {
  const RiveHero({
    super.key,
    required this.asset,
    required this.fallback,
    this.stateMachine,
    this.fit = Fit.contain,
    this.loadedHeight,
  });

  final String asset;
  final Widget fallback;

  /// null = the file's default state machine / animation.
  final String? stateMachine;
  final Fit fit;

  /// Height given to the animation once it has loaded (the fallback keeps its own size).
  final double? loadedHeight;

  @override
  State<RiveHero> createState() => _RiveHeroState();
}

class _RiveHeroState extends State<RiveHero> {
  FileLoader? _loader;

  @override
  void initState() {
    super.initState();
    if (RiveNative.isInitialized) {
      _loader = FileLoader.fromAsset(widget.asset, riveFactory: Factory.rive);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loader = _loader;
    if (loader == null || PrilaMotion.reduced(context)) return widget.fallback;
    return RiveWidgetBuilder(
      fileLoader: loader,
      stateMachineSelector: widget.stateMachine == null
          ? const StateMachineDefault()
          : StateMachineNamed(widget.stateMachine!),
      builder: (context, state) => switch (state) {
        RiveLoaded(:final controller) => SizedBox(
          height: widget.loadedHeight,
          child: RepaintBoundary(
            child: RiveWidget(controller: controller, fit: widget.fit),
          ),
        ),
        // Loading or failed: keep the proven Flutter widget on screen.
        RiveLoading() || RiveFailed() => widget.fallback,
      },
    );
  }
}
