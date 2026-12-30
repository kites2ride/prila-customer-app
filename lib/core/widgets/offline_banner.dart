import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/network/connectivity_status.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Mounted once in `MaterialApp.router(builder:)`. When [offlineProvider] is true, a thin amber
/// "No internet connection" strip slides down from under the status bar and the app below it is
/// pushed down (its top safe-area inset is handed to the strip, so nothing is covered).
/// Reduce-motion: shows/hides instantly.
class OfflineBannerHost extends ConsumerStatefulWidget {
  const OfflineBannerHost({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<OfflineBannerHost> createState() => _OfflineBannerHostState();
}

class _OfflineBannerHostState extends ConsumerState<OfflineBannerHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: PrilaMotion.normal,
    value: ref.read(offlineProvider) ? 1 : 0,
  );

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _onChange(bool offline) {
    if (PrilaMotion.reduced(context)) {
      _t.value = offline ? 1 : 0;
    } else if (offline) {
      _t.animateTo(1, curve: PrilaMotion.curve);
    } else {
      _t.animateBack(0, curve: PrilaMotion.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(offlineProvider, (_, next) => _onChange(next));
    final mq = MediaQuery.of(context);
    final inset = mq.padding.top;
    final child = widget.child;
    return AnimatedBuilder(
      animation: _t,
      child: child,
      builder: (context, child) {
        final t = _t.value;
        // Same tree shape in every state so the app below never loses its state.
        return Column(
          children: [
            if (t > 0)
              ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: t,
                  child: Opacity(opacity: t.clamp(0.0, 1.0), child: OfflineStrip(topInset: inset)),
                ),
              )
            else
              const SizedBox.shrink(),
            Expanded(
              child: MediaQuery(
                data: mq.copyWith(
                  padding: mq.padding.copyWith(top: inset * (1 - t)),
                  viewPadding: mq.viewPadding.copyWith(
                    top: (mq.viewPadding.top - inset * t).clamp(0.0, double.infinity),
                  ),
                ),
                child: child!,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The strip itself: status-bar inset + one line of text. Flat, theme tokens only.
class OfflineStrip extends StatelessWidget {
  const OfflineStrip({super.key, this.topInset = 0});
  final double topInset;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = AppLocalizations.of(context).noInternet;
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: ColoredBox(
        // warnSoft is translucent in dark mode: lay it on the app background.
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: c.warnSoft,
            border: Border(bottom: BorderSide(color: c.warnAccent.withValues(alpha: 0.4))),
          ),
          padding: EdgeInsets.fromLTRB(PrilaSpace.lg, topInset + PrilaSpace.xs, PrilaSpace.lg, PrilaSpace.xs),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.wifiOff, size: 16, color: c.warnAccent),
                const SizedBox(width: PrilaSpace.sm),
                Flexible(
                  child: Text(
                    text,
                    key: const ValueKey('offline-banner-text'),
                    // Wraps rather than truncates at large text sizes / long translations.
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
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
