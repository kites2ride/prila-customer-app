import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/widgets/prila_logo.dart';
import 'package:customer/features/analytics/data/analytics_repository.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/profile/data/account_profile.dart';

/// Launch splash: ONE controller drives the whole choreography.
///
///  0 – 350 ms   lock-in: the 3-swoosh mark (same size/position as the native launch icon) settles.
///  300 – 750 ms wordmark + tagline reveal beneath the mark.
///  750 – 1250 ms morph out: the page route (fade-up, see `prilaMorphPage`) takes over while this
///                lockup drifts up and fades, so black never flashes to white.
///
/// Returning (signed-in) riders skip the long hold and exit as soon as the lock-in is done and the
/// session check finished. With "remove animations" on, the full logo shows at once and hands off instantly.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> with SingleTickerProviderStateMixin {
  // Timeline, in controller units (total = 1250 ms).
  static const _total = Duration(milliseconds: 1250);
  static const _lockEnd = 350 / 1250;
  static const _revealStart = 300 / 1250;
  static const _revealEnd = 750 / 1250;
  static const _exitStart = 750 / 1250;

  late final AnimationController _c = AnimationController(vsync: this, duration: _total);
  final _clock = Stopwatch()..start();
  var _exitFrom = 2.0; // > 1 = not exiting yet
  var _reduced = false;
  var _started = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _c.value = _exitStart; // everything visible, nothing moving
    } else {
      _c.animateTo(_exitStart, duration: _total * _exitStart, curve: Curves.linear);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    // Admin support / emergency numbers: cache first, refreshed in the background, so the pre-login Help is ready.
    ref.read(supportConfigProvider);
    await ref.read(bootstrapProvider.notifier).refresh();
    ref.read(analyticsRepositoryProvider).track(name: 'app_open');
    if (!mounted) return;
    final authed = await ref.read(authRepositoryProvider).hasSession();
    if (!mounted) return;
    if (authed) {
      // Ask the server whether Basic Details are done (offline: keep the cached answer). The router
      // sends an unfinished profile to Basic Details, never to Home.
      try {
        final p = await ref.read(accountProfileRepositoryProvider).fetch();
        await ref.read(secureStoreProvider).write(SecureStore.profileCompletedKey, p.profileComplete ? '1' : '0');
      } catch (_) {}
      if (!mounted) return;
    }
    // Minimum hold so the brand moment reads: full for first-time riders, lock-in only for returning ones.
    final hold = _reduced
        ? const Duration(milliseconds: 400)
        : authed
            ? _total * _lockEnd
            : _total * _exitStart;
    final left = hold - _clock.elapsed;
    if (left > Duration.zero) await Future<void>.delayed(left);
    if (!mounted) return;
    _startExit(authed);
    context.go(authed ? '/home' : '/permissions');
  }

  void _startExit(bool authed) {
    if (_reduced) return;
    _c.stop();
    _exitFrom = _c.value;
    // Fire and forget: the page may be disposed by the route change before this completes.
    _c.animateTo(1, duration: Duration(milliseconds: authed ? 260 : 500), curve: Curves.linear).ignore();
  }

  @override
  Widget build(BuildContext context) {
    // Splash always uses the dark brand canvas (matches launcher icon and
    // native launch screen), regardless of the app theme.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: PrilaColors.splashCanvas,
        body: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final v = _c.value;
            final lock = (v / _lockEnd).clamp(0.0, 1.0);
            final reveal = Curves.easeOutCubic.transform(((v - _revealStart) / (_revealEnd - _revealStart)).clamp(0.0, 1.0));
            final exit = _exitFrom > 1 ? 0.0 : Curves.easeInCubic.transform(((v - _exitFrom) / (1 - _exitFrom)).clamp(0.0, 1.0));
            return Opacity(
              opacity: 1 - exit,
              child: Center(
                child: _SplashLockup(
                  scale: _lockScale.transform(lock),
                  turns: _lockTurns.transform(lock),
                  reveal: reveal,
                  // Settle the finished lockup toward optical centre, then lift away on exit.
                  dy: -26 * reveal - 30 * exit,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Frame 0 is scale 1 / rotation 0 so the hand-off from the native splash has no jump; the mark
  // presses in slightly, then springs back.
  static final _lockScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.93).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
    TweenSequenceItem(tween: Tween(begin: 0.93, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack)), weight: 70),
  ]);
  static final _lockTurns = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.03).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
    TweenSequenceItem(tween: Tween(begin: -0.03, end: 0.0).chain(CurveTween(curve: Curves.easeOutBack)), weight: 70),
  ]);
}

/// The brand lockup. The 3-swoosh mark is its own layer ([_SwooshMark]) so three separate swoosh
/// assets can replace it later without touching the choreography; the full logo (mark + wordmark +
/// tagline) is wiped in beneath it. The full logo's own mark sits exactly over the mark layer, so
/// there is only ever ONE visible mark.
class _SplashLockup extends StatelessWidget {
  const _SplashLockup({required this.scale, required this.turns, required this.reveal, required this.dy});

  final double scale;
  final double turns;
  final double reveal;
  final double dy;

  /// Native launch icon: the mark is 150 dp wide, centred (android/.../drawable*/splash.png).
  static const markBox = 150.0;

  // Geometry of the mark inside assets/brand/prila-logo-full-dark.png (280x263 px): 177x161 px at (64, 0).
  static const _fullPxW = 280.0;
  static const _fullMarkPxW = 177.0;
  static const _fullMarkPxLeft = 64.0;
  static const _k = markBox / _fullMarkPxW; // asset px → dp
  static const _markH = 120 * markBox / 132; // prila-mark.png is 132x120, contained in the box

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, dy),
      child: Transform.rotate(
        angle: turns * 2 * math.pi,
        child: Transform.scale(
          scale: scale,
          child: SizedBox(
            width: markBox,
            height: markBox,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: _SwooshMark(size: markBox)),
                if (reveal > 0)
                  Positioned(
                    left: -_fullMarkPxLeft * _k,
                    top: (markBox - _markH) / 2,
                    width: _fullPxW * _k,
                    child: Opacity(
                      opacity: reveal,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: reveal,
                          child: const PrilaLogo.full(width: _fullPxW * _k, onDark: true),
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

/// The 3-swoosh mark. Single official asset today; replace the body with three stacked swoosh
/// layers (animated individually) if separate assets are added.
class _SwooshMark extends StatelessWidget {
  const _SwooshMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => PrilaLogo.mark(size: size);
}
