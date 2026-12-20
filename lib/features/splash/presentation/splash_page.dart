import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/widgets/prila_logo.dart';
import 'package:customer/core/widgets/rive_hero.dart';
import 'package:customer/features/analytics/data/analytics_repository.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/profile/data/account_profile.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    // Admin support / emergency numbers: cache first, refreshed in the background, so the pre-login Help is ready.
    ref.read(supportConfigProvider);
    await ref.read(bootstrapProvider.notifier).refresh();
    ref.read(analyticsRepositoryProvider).track(name: 'app_open');
    await Future<void>.delayed(const Duration(milliseconds: 600));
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
    context.go(authed ? '/home' : '/permissions');
  }

  @override
  Widget build(BuildContext context) {
    // Splash always uses the dark brand canvas (matches launcher icon and
    // native launch screen), regardless of the app theme.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: PrilaColors.splashCanvas,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // assets/rive/splash.riv (optional). Missing or failing file = the normal mark.
              const SizedBox(
                width: 120,
                height: 120,
                child: RiveHero(asset: 'assets/rive/splash.riv', fallback: PrilaLogo.mark(size: 120)),
              ),
              const SizedBox(height: 28),
              const PrilaLogo.full(width: 240, onDark: true),
            ],
          ),
        ),
      ),
    );
  }
}
