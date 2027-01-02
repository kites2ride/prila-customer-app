import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rive/rive.dart' show RiveNative;
import 'package:customer/core/config/app_env.dart';
import 'package:customer/core/firebase/crashlytics_bootstrap.dart';
import 'package:customer/core/licenses/font_licenses.dart';
import 'package:customer/core/locale/locale_controller.dart';
import 'package:customer/core/maps/vehicle_marker_factory.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/core/storage/picker_cache.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/theme/theme_mode_controller.dart';
import 'package:customer/core/widgets/offline_banner.dart';
import 'package:customer/features/push/customer_notification_service.dart';
import 'package:customer/features/settings/presentation/shortcut_host.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:customer/l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // Edge-to-edge so the floating nav capsule can hover over the content.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  AppEnv.assertSecureForRelease();
  await bootstrapCrashlytics();
  // Once, for the Splash and Searching heroes. If the native lib can't load, RiveHero shows the Flutter fallback.
  try {
    await RiveNative.init();
  } catch (_) {}
  // FCM background / killed-app handler (top level). No-op if Firebase is not configured.
  try {
    FirebaseMessaging.onBackgroundMessage(customerFirebaseMessagingBackgroundHandler);
  } catch (_) {}
  runApp(const ProviderScope(child: PrilaCustomerApp()));
}

class PrilaCustomerApp extends ConsumerStatefulWidget {
  const PrilaCustomerApp({super.key});

  @override
  ConsumerState<PrilaCustomerApp> createState() => _PrilaCustomerAppState();
}

class _PrilaCustomerAppState extends ConsumerState<PrilaCustomerApp>
    with SingleTickerProviderStateMixin {
  // Built once: constructing ThemeData inside build() made every rebuild (and the theme flip frame) heavy.
  static final _lightTheme = PrilaTheme.light();
  static final _darkTheme = PrilaTheme.dark();

  /// Light ↔ dark as a true cross-fade. MaterialApp's own theme lerp is off (many widgets pick colours
  /// with `dark ? a : b`, so they snapped while the rest faded, and the map swaps style instantly).
  /// Instead: snapshot the current screen, flip the theme underneath in one frame, then fade the old
  /// snapshot away. No flash through a solid colour, and a slow rebuild frame is hidden by the snapshot.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  final _boundaryKey = GlobalKey();

  late ThemeMode _applied = ref.read(themeModeProvider);
  int _seenSwitch = 0;
  var _running = false;
  ui.Image? _snapshot;

  /// After the first frame, so start-up is not delayed: no ID photo survives from the last run.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(pickerCacheProvider).cleanAtStartup();
    });
  }

  var _iconsWarmed = false;

  /// Draws the vehicle marker bitmaps (bike / auto / parcel / logistics) once at startup, so no map
  /// screen decodes them on a location update. They are cached per device pixel ratio.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iconsWarmed) return;
    _iconsWarmed = true;
    VehicleMarkerFactory.preload(
      MediaQuery.devicePixelRatioOf(context),
    ).catchError((_) {});
  }

  @override
  void dispose() {
    _fade.dispose();
    _snapshot?.dispose();
    super.dispose();
  }

  double _snapshotRatio(BuildContext context) =>
      math.min(MediaQuery.devicePixelRatioOf(context), 1.25);

  Future<ui.Image?> _capture() async {
    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;
      // Capped ratio: a full-resolution grab of a modern phone screen is ~10 MB and delays the switch.
      // It lives ~240 ms while fading out, so the slightly softer edges are not noticeable.
      return await boundary.toImage(pixelRatio: _snapshotRatio(context));
    } catch (_) {
      return null; // never block the switch because a snapshot failed
    }
  }

  Future<void> _onMode(ThemeMode next) async {
    final userTap = ref.read(themeUserSwitchProvider) != _seenSwitch;
    _seenSwitch = ref.read(themeUserSwitchProvider);
    final reduced = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (!userTap || reduced || _running) {
      if (!_running) setState(() => _applied = next);
      return;
    }
    _running = true;
    final clock = Stopwatch()..start();
    // Still the OLD theme here: _applied has not changed yet.
    final shot = await _capture();
    if (kDebugMode) {
      debugPrint('theme switch: snapshot ${clock.elapsedMilliseconds} ms');
    }
    if (!mounted) return;
    if (shot == null) {
      setState(() => _applied = ref.read(themeModeProvider));
      _running = false;
      return;
    }
    _snapshot?.dispose();
    _fade.value = 1;
    setState(() {
      _snapshot = shot;
      _applied = ref.read(themeModeProvider);
    });
    await WidgetsBinding
        .instance
        .endOfFrame; // new theme painted under the snapshot
    if (kDebugMode) {
      debugPrint(
        'theme switch: flipped after ${clock.elapsedMilliseconds} ms (debug builds are much slower than release)',
      );
    }
    if (!mounted) return;
    await _fade.animateTo(0, curve: Curves.easeOut);
    if (!mounted) return;
    setState(() {
      _snapshot?.dispose();
      _snapshot = null;
    });
    _running = false;
    // Toggled again mid-transition: land on the latest choice.
    if (_applied != ref.read(themeModeProvider)) {
      setState(() => _applied = ref.read(themeModeProvider));
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    ref.listen<ThemeMode>(themeModeProvider, (_, next) => _onMode(next));
    return MaterialApp.router(
      title: 'Prila',
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: _applied,
      themeAnimationDuration: Duration.zero,
      routerConfig: router,
      // Accessibility without overflow: honour the user's text size, but cap it.
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        // Transparent bars; icons contrast with the screen (iOS reads statusBarBrightness inverted).
        final overlay = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
          systemNavigationBarIconBrightness: dark
              ? Brightness.light
              : Brightness.dark,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.3,
            child: Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: OfflineBannerHost(
                      child: ShortcutHost(child: child ?? const SizedBox.shrink()),
                    ),
                  ),
                ),
                if (_snapshot != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: FadeTransition(
                        opacity: _fade,
                        child: RawImage(
                          image: _snapshot,
                          fit: BoxFit.fill,
                          scale: _snapshotRatio(context),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      locale: ref.watch(localeProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      debugShowCheckedModeBanner: false,
    );
  }
}
