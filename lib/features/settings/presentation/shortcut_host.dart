import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/locale/locale_controller.dart';
import 'package:customer/core/router/app_router.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';
import 'package:customer/features/settings/data/pin_shortcut_service.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Registers the long-press app icon quick actions (localized, refreshed on language / saved place
/// changes) and turns a tapped one into a [pendingShortcutProvider] target that Home resumes.
class ShortcutHost extends ConsumerStatefulWidget {
  const ShortcutHost({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ShortcutHost> createState() => _ShortcutHostState();
}

class _ShortcutHostState extends ConsumerState<ShortcutHost> {
  @override
  void initState() {
    super.initState();
    final client = ref.read(quickActionsClientProvider);
    client.initialize((type) {
      final target = ShortcutTarget.fromQuickActionType(type);
      if (target == null) return;
      ref.read(pendingShortcutProvider.notifier).state = target;
      // Cold start: Splash goes Home by itself. Already running elsewhere: bring Home forward.
      final router = ref.read(appRouterProvider);
      final path = router.routeInformationProvider.value.uri.path;
      if (path != '/splash' && path != '/home') router.go('/home');
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  void _sync() {
    if (!mounted) return;
    final l10n = lookupAppLocalizations(ref.read(localeProvider));
    ref.read(quickActionsClientProvider).setItems([
      (type: ShortcutTarget.book.quickActionType, title: l10n.shortcutBookRide),
      (type: ShortcutTarget.home.quickActionType, title: l10n.shortcutRideHome),
      (type: ShortcutTarget.work.quickActionType, title: l10n.shortcutRideWork),
      (type: ShortcutTarget.rides.quickActionType, title: l10n.shortcutYourRides),
    ]);
    // Pinned favourite shortcuts follow the rider's favourites (label refresh, disable when deleted).
    final mine = ref.read(authSessionProvider).valueOrNull == true ? ref.read(myPlacesProvider).valueOrNull : null;
    if (mine != null) {
      ref.read(pinShortcutServiceProvider).syncFavourites([
        for (final s in mine.saved)
          (
            id: PinShortcutService.idFor(s.label),
            label: s.label == SavedLabel.home ? l10n.shortcutRideHome : l10n.shortcutRideWork,
            routeUri: (s.label == SavedLabel.home ? ShortcutTarget.home : ShortcutTarget.work).toUri(),
          ),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(localeProvider, (_, __) => _sync());
    // Saved places are only loaded for a signed-in rider.
    if (ref.watch(authSessionProvider).valueOrNull == true) {
      ref.listen(myPlacesProvider, (_, __) => _sync());
    }
    return widget.child;
  }
}
