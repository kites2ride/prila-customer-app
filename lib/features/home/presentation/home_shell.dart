import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/config/service_config.dart';
import 'package:customer/core/config/service_copy.dart';
import 'package:customer/features/notifications/application/notification_inbox.dart';
import 'package:customer/features/home/presentation/coming_soon_sheet.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/animated_search_border.dart';
import 'package:customer/features/home/presentation/recent_destinations_card.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';
import 'package:customer/core/widgets/prila_app_header.dart';
import 'package:customer/core/widgets/prila_bottom_nav.dart';
import 'package:customer/core/widgets/rotating_hint.dart';
import 'package:customer/core/widgets/prila_map.dart';
import 'package:customer/services/location_accuracy_service.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/account/presentation/account_actions.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/home/application/current_area.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/features/push/push_bootstrap.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/features/rides/presentation/ride_history_tab.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:permission_handler/permission_handler.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  var _index = 0;

  @override
  void initState() {
    super.initState();
    // Warm the map style so the first map screen (e.g. a recent-place booking) paints styled at once.
    ref.read(mapStylesProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(rideSessionProvider.notifier).refreshActive();
      if (!mounted) return;
      await bootstrapPush(ProviderScope.containerOf(context, listen: false));
      final loc = await Permission.locationWhenInUse.status;
      final notif = await Permission.notification.status;
      await ref
          .read(devicesRepositoryProvider)
          .syncPermissions(
            locationPermission: loc.isGranted
                ? 'whileInUse'
                : loc.isPermanentlyDenied
                ? 'denied'
                : 'unknown',
            notificationPermission: notif.isGranted
                ? 'granted'
                : notif.isDenied
                ? 'denied'
                : 'unknown',
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pages = [
      const _HomeTab(),
      const RideHistoryTab(),
      const WalletTab(),
      AccountTab(onSelectTab: (i) => setState(() => _index = i)),
    ];
    final labels = [l10n.homeTitle, l10n.ridesTab, l10n.wallet, l10n.account];
    final body = IndexedStack(index: _index, children: pages);
    final bg = context.prilaColors.bgScreen;
    if (context.isExpanded) {
      return Scaffold(
        backgroundColor: bg,
        body: Row(
          children: [
            PrilaNavRail(
              index: _index,
              onChanged: (i) => setState(() => _index = i),
              labels: labels,
            ),
            Expanded(child: body),
          ],
        ),
      );
    }
    return Scaffold(
      extendBody: true,
      backgroundColor: bg,
      body: body,
      bottomNavigationBar: PrilaBottomNav(
        index: _index,
        onChanged: (i) => setState(() => _index = i),
        labels: labels,
      ),
    );
  }
}

class _HomeTab extends ConsumerStatefulWidget {
  const _HomeTab();

  @override
  ConsumerState<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends ConsumerState<_HomeTab>
    with WidgetsBindingObserver {
  var _locationOff = false; // shows the "Location is off • Tap to turn on" chip
  var _locating = false; // spinner + "Finding your location…" in the pickup header
  var _isPromptOpen = false; // one permission / Google-dialog round at a time
  StreamSubscription<bool>? _statusSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(serviceConfigProvider.notifier).refresh(); // Home load
      _autoPrompt();
      // Live GPS switch: turned off while the app is open → Google dialog right away.
      _statusSub = ref
          .read(locationAccuracyServiceProvider)
          .serviceStatus()
          .listen(_onServiceStatus);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _statusSub?.cancel();
    super.dispose();
  }

  /// Launch / back from Settings or the system dialog: re-check and prompt if location is off.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(serviceConfigProvider.notifier).refresh(); // admin toggles apply without a restart
      _autoPrompt();
    }
  }

  void _onServiceStatus(bool on) {
    if (!mounted) return;
    if (on) {
      ref.read(locationDeclinedProvider.notifier).state = false; // fresh start once GPS is back
      if (_locationOff && !_isPromptOpen) _onEnabled();
    } else {
      _autoPrompt();
    }
  }

  /// If location is off and the rider has not just said "No, thanks", open Google's "Turn on" dialog.
  Future<void> _autoPrompt() async {
    if (_isPromptOpen || !mounted) return;
    final on = await ref.read(locationAccuracyServiceProvider).serviceEnabled();
    if (!mounted || _isPromptOpen) return;
    if (on) {
      ref.read(locationDeclinedProvider.notifier).state = false;
      if (_locationOff) {
        await _onEnabled();
      } else {
        await _refreshServiceArea();
      }
      return;
    }
    if (ref.read(locationDeclinedProvider)) {
      setState(() => _locationOff = true); // declined already: chip only, no popup loop
      return;
    }
    await _requestLocation();
  }

  /// Chip tap: forget the earlier "No, thanks" and ask again.
  Future<void> _onChipTap() {
    ref.read(locationDeclinedProvider.notifier).state = false;
    return _requestLocation();
  }

  /// Permission + Google dialog, then react to the answer.
  Future<void> _requestLocation() async {
    if (_isPromptOpen) return;
    _isPromptOpen = true;
    final AccuracyOutcome outcome;
    try {
      outcome = await ref.read(locationAccuracyServiceProvider).ensure();
    } finally {
      _isPromptOpen = false;
    }
    if (!mounted) return;
    switch (outcome) {
      case AccuracyOutcome.enabled:
        await _onEnabled();
      case AccuracyOutcome.declined:
      case AccuracyOutcome.permissionDenied:
        ref.read(locationDeclinedProvider.notifier).state = true;
        setState(() => _locationOff = true);
      case AccuracyOutcome.permissionDeniedForever:
        ref.read(locationDeclinedProvider.notifier).state = true;
        setState(() => _locationOff = true);
        await _showOpenSettings();
    }
  }

  /// Location is on: lock the GPS fix, resolve the address, refresh the service area.
  Future<void> _onEnabled() async {
    setState(() {
      _locationOff = false;
      _locating = true;
    });
    ref.invalidate(currentAreaProvider);
    try {
      await ref.read(currentAreaProvider.future); // GPS fix + reverse geocode
      await _refreshServiceArea();
    } catch (_) {
      // header falls back to "Current location"
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _refreshServiceArea() async {
    final loc = await ref.read(locationServiceProvider).current(request: false);
    if (loc is LocationOk && mounted) {
      await ref
          .read(bootstrapProvider.notifier)
          .refresh(lat: loc.position.latitude, lng: loc.position.longitude);
    }
  }

  Future<void> _showOpenSettings() async {
    final l10n = AppLocalizations.of(context);
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(LucideIcons.mapPinOff),
        title: Text(l10n.locationPromptTitle),
        content: Text(l10n.locationNeeded),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.noThanks),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.openSettings),
          ),
        ],
      ),
    );
    if (open == true) await ref.read(locationAccuracyServiceProvider).openAppSettings();
  }

  List<ServiceTile> _services(BootstrapConfig? cfg) =>
      [...(cfg?.services ?? const <ServiceTile>[])]
        ..sort((a, b) => a.order.compareTo(b.order));

  /// Services as Home shows them: hidden ones removed, Coming Soon ones flagged.
  List<HomeService> _homeServices(BootstrapConfig? cfg) => applyServiceConfig(
    _services(cfg),
    ref.watch(serviceConfigProvider).services,
  );

  /// First service a rider can actually book (skips Coming Soon).
  ServiceTile? _firstBookable(List<HomeService> list) {
    for (final s in list) {
      if (!s.comingSoon) return s.tile;
    }
    return null;
  }

  void _showComingSoon(HomeService s) {
    HapticFeedback.lightImpact();
    showComingSoonSheet(
      context,
      type: s.tile.type,
      name: s.tile.name,
      message: s.comingSoonMessage,
    );
  }

  void _onServiceTap(HomeService s) {
    if (s.comingSoon) {
      _showComingSoon(s);
      return;
    }
    _book(s.tile);
  }

  /// Re-reads the visibility config right now (short wait, fails open) and returns the service as
  /// it stands: null = hidden meanwhile. Closes the window where this phone's copy is stale.
  Future<HomeService?> _fresh(String type) async {
    try {
      await ref
          .read(serviceConfigProvider.notifier)
          .refresh()
          .timeout(const Duration(milliseconds: 1200));
    } catch (_) {
      // offline / slow: go with what we have
    }
    if (!mounted) return null;
    final list = applyServiceConfig(
      _services(ref.read(bootstrapProvider).valueOrNull),
      ref.read(serviceConfigProvider).services,
    );
    for (final s in list) {
      if (s.tile.type == type) return s;
    }
    return null;
  }

  Future<void> _book(ServiceTile? service, {PlacePoint? drop}) async {
    if (service == null) return;
    // A recent place is a one-tap trip (no wait); the booking screen re-checks on entry too.
    if (drop == null) {
      final fresh = await _fresh(service.type);
      if (!mounted || fresh == null) return;
      if (fresh.comingSoon) {
        _showComingSoon(fresh);
        return;
      }
    }
    ref
        .read(bookingDraftProvider.notifier)
        .start(
          serviceType: service.type,
          serviceName: service.name,
          drop: drop,
          resetPickup: drop != null,
        );
    // A recent place is a one-tap trip: open the vehicle / fare screen INSTANTLY. It resolves the
    // rider's current location itself (behind its loading state), so there is no wait on Home.
    if (drop != null) {
      context.push('/book/confirm', extra: 'recent');
    } else {
      context.push('/book');
    }
  }

  /// Tap on the "Pickup from" address: open search focused on the pickup field.
  void _editPickup() {
    final svc = _firstBookable(
      applyServiceConfig(
        _services(ref.read(bootstrapProvider).valueOrNull),
        ref.read(serviceConfigProvider).services,
      ),
    );
    if (svc == null) return;
    ref
        .read(bookingDraftProvider.notifier)
        .start(serviceType: svc.type, serviceName: svc.name);
    context.push('/book?focus=pickup');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cfg = ref.watch(bootstrapProvider).valueOrNull;
    final services = _homeServices(cfg);
    final servicesReady = ref.watch(serviceConfigProvider).ready;
    final primary = _firstBookable(services);
    final active = ref.watch(rideSessionProvider).valueOrNull;
    // Fresh answer if we have it; otherwise the copy saved on this device; otherwise nothing yet.
    final mine =
        ref.watch(myPlacesProvider).valueOrNull ??
        ref.watch(cachedMyPlacesProvider).valueOrNull ??
        const MyPlaces();
    // Brand-new riders (no past trip) get no card; others see their latest 2 destinations.
    final recents = recentTrips(mine.recents);
    final flags = cfg?.flags ?? {};

    final area = ref.watch(currentAreaProvider).valueOrNull;
    final promoVisible =
        cfg?.promoEnabled == true &&
        (cfg?.promoTitle?.trim().isNotEmpty ?? false);

    final header = <Widget>[
      PrilaAppHeader(
        pickupLabel: l10n.pickupFrom,
        address: area ??
            (_locationOff ? l10n.setPickupLocation : l10n.currentLocation),
        loading: _locating,
        loadingLabel: l10n.findingLocation,
        onAddressTap: primary == null ? null : _editPickup,
        bellBadge: (ref.watch(unreadNotificationsProvider).valueOrNull ?? 0) > 0,
        onBell: () async {
          await context.push('/notifications');
          ref.invalidate(unreadNotificationsProvider);
        },
      ),
      if (_locationOff) ...[
        const SizedBox(height: 12),
        _LocationOffChip(
          text: l10n.locationOffBanner,
          onTap: _onChipTap,
        ),
      ],
      if (active != null) ...[
        const SizedBox(height: 16),
        _ActiveRideCard(
          serviceType: active['serviceType']?.toString() ?? 'bike',
          onTap: () {
            final id = active['id'] as String?;
            if (id != null) context.push('/ride/$id');
          },
        ),
      ],
      if (cfg?.inServiceArea == false && cfg?.serviceAreaMessage != null) ...[
        const SizedBox(height: 16),
        _Notice(icon: LucideIcons.mapPinOff, text: cfg!.serviceAreaMessage!),
      ],
      const SizedBox(height: 12),
      _WhereToBar(
        label: l10n.whereTo,
        nowLabel: l10n.nowLabel,
        hints: [
          l10n.hintSearchHome,
          l10n.hintSearchWork,
          l10n.hintRailway,
          l10n.hintBusStand,
        ],
        onTap: () => _book(primary),
      ),
      if (recents.isNotEmpty) ...[
        const SizedBox(height: 12),
        RecentDestinationsCard(
          places: recents,
          onTap: (p) => _book(primary, drop: p),
        ),
      ],
      const SizedBox(height: 16),
      if (servicesReady)
        _ServiceGrid(
          services: services,
          hadServices: _services(cfg).isNotEmpty,
          onTap: _onServiceTap,
        ),
      if (promoVisible) ...[
        const SizedBox(height: 16),
        _PromoBanner(
          title: cfg!.promoTitle!.trim(),
          subtitle: cfg.promoBody ?? '',
          cta: cfg.promoCta ?? l10n.apply,
          onTap: cfg.promoAction == null
              ? null
              : () => runAccountAction(context, cfg.promoAction!),
        ),
      ],
    ];

    final secondary = <Widget>[
      if (flags['coupons'] == true ||
          flags['student_coupon'] == true ||
          flags['prila_shakti'] == true)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (flags['coupons'] == true) Chip(label: Text(l10n.couponsOn)),
            if (flags['student_coupon'] == true)
              Chip(label: Text(l10n.studentCoupon)),
            if (flags['prila_shakti'] == true)
              Chip(label: Text(l10n.prilaShakti)),
          ],
        ),
    ];

    // Tablets / landscape: two columns (book on the left, places & offers on the right).
    final twoColumns = context.isExpanded;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myPlacesProvider);
          ref.invalidate(currentAreaProvider);
          await Future.wait([
            ref.read(serviceConfigProvider.notifier).refresh(),
            ref.read(rideSessionProvider.notifier).refreshActive(),
          ]);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            twoColumns ? 24 : 16,
            12,
            twoColumns ? 24 : 16,
            context.navBottomSpace,
          ),
          children: [
            PrilaMaxWidth(
              maxWidth: twoColumns
                  ? PrilaBreakpoints.content
                  : PrilaBreakpoints.column + 120,
              child: twoColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: header,
                          ),
                        ),
                        const SizedBox(width: 32),
                        Expanded(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 56),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: secondary,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...header,
                        const SizedBox(height: 24),
                        ...secondary,
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Where to?" — white pill on the grey scaffold: hairline border, very soft shadow, 54px, radius 16.
class _WhereToBar extends StatelessWidget {
  const _WhereToBar({
    required this.label,
    required this.nowLabel,
    required this.hints,
    required this.onTap,
  });
  final String label;
  final String nowLabel;
  final List<String> hints;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: AnimatedSearchBorder(
        borderRadius: PrilaRadius.card,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bgPrimary,
            borderRadius: BorderRadius.circular(PrilaRadius.card),
            border: Border.all(color: c.borderDefault),
            boxShadow: c.searchShadow,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(PrilaRadius.card),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 54),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PrilaSpace.lg,
                    vertical: PrilaSpace.sm,
                  ),
                  child: Row(
                    children: [
                      TripDot(color: c.pickupGreen),
                      const SizedBox(width: PrilaSpace.md),
                      Expanded(
                        child: RotatingHint(first: label, hints: hints),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: c.bgSecondary,
                          borderRadius: BorderRadius.circular(PrilaRadius.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.clock,
                              size: 14,
                              color: c.textPrimary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              nowLabel,
                              style: text.labelMedium?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slim dark banner between the services and recents. Text and button come from the server promo
/// (`home_promo`); the button only shows when the promo has a valid deep link.
class _PromoBanner extends StatelessWidget {
  const _PromoBanner({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(
        horizontal: PrilaSpace.lg,
        vertical: PrilaSpace.md,
      ),
      decoration: BoxDecoration(
        color: c.brandDark,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.textOnDark,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: c.textOnDarkMuted),
                  ),
                ],
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: PrilaSpace.md),
            Material(
              color: c.brandAccent,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 36,
                    minWidth: 64,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        cta,
                        style: text.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.textOnAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Recent place: 12px vertical padding, bold name + muted one-line area.
/// 2-column compact service cards (4 on wide screens), 94px tall, 12px gaps. Subtitle / badge come
/// from the server when sent, otherwise the app's per-type defaults.
///
/// Layout adapts to how many services are visible: 4 = grid, 3 = two tiles + one full-width tile,
/// 2 = side by side, 1 = one full-width tile, 0 = a flat "unavailable" card. Coming Soon tiles
/// stay in place, muted, with a "Coming Soon" pill instead of the promo badge.
class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({
    required this.services,
    required this.hadServices,
    required this.onTap,
  });
  final List<HomeService> services;

  /// The server sent tiles at all (false = nothing to show and nothing to explain).
  final bool hadServices;
  final void Function(HomeService) onTap;

  String _badge(AppLocalizations l10n, String lang, HomeService s) {
    if (s.comingSoon) return l10n.comingSoonBadge;
    final fromServer = s.tile.badge.resolve(lang);
    if (fromServer.isNotEmpty) return fromServer;
    return s.tile.type == 'bike' ? l10n.badgeFastest : '';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (services.isEmpty) {
      return hadServices
          ? _ServicesUnavailableCard(text: l10n.servicesUnavailable)
          : const SizedBox.shrink();
    }
    final lang = Localizations.localeOf(context).languageCode;
    Widget card(HomeService s, {bool wide = false}) => _ServiceTileCard(
      type: s.tile.type,
      label: s.tile.name,
      subtitle: serviceSubtitle(l10n, lang, s.tile),
      badge: _badge(l10n, lang, s),
      comingSoon: s.comingSoon,
      wide: wide,
      onTap: () => onTap(s),
    );
    return LayoutBuilder(
      builder: (context, c) {
        const gap = PrilaSpace.md;
        final n = services.length;
        switch (n) {
          case 1:
            return card(services[0], wide: true);
          case 2:
            return Row(
              children: [
                Expanded(child: card(services[0])),
                const SizedBox(width: gap),
                Expanded(child: card(services[1])),
              ],
            );
          case 3:
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: card(services[0])),
                    const SizedBox(width: gap),
                    Expanded(child: card(services[1])),
                  ],
                ),
                const SizedBox(height: 10),
                card(services[2], wide: true),
              ],
            );
          default:
            final cols = c.maxWidth >= 640 ? 4 : 2;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: 10,
              children: [
                for (final s in services) SizedBox(width: w, child: card(s)),
              ],
            );
        }
      },
    );
  }
}

/// Every service is hidden: one flat, centred card instead of an empty hole.
class _ServicesUnavailableCard extends StatelessWidget {
  const _ServicesUnavailableCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final style = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: PrilaSpace.xl,
        vertical: PrilaSpace.xxl,
      ),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderNav),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: style.bodyMedium?.copyWith(color: c.textSecondary),
      ),
    );
  }
}

/// Fixed-height card so every tile in the grid lines up: 102px in the 2-column grid, 76px when it
/// is the full-width tile. Text across the top, badge bottom-left, icon bottom-right (one baseline).
/// White card, 16px radius, 1px hairline border and a barely-there shadow.
class _ServiceTileCard extends StatelessWidget {
  const _ServiceTileCard({
    required this.type,
    required this.label,
    required this.subtitle,
    required this.badge,
    required this.onTap,
    this.comingSoon = false,
    this.wide = false,
  });
  final String type;
  final String label;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  /// Muted icon/subtitle and an amber "Coming Soon" pill in place of the promo badge.
  final bool comingSoon;

  /// Full-width tile (1 service, or the 3rd of 3): compact 76px.
  final bool wide;

  static const double tallHeight = 102;
  static const double wideHeight = 76;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(PrilaRadius.card);
    final dim = comingSoon ? 0.72 : 1.0;

    final icon = Opacity(
      opacity: dim,
      child: PrilaVehicleIcon.fromString(
        type,
        boxSize: 42,
        iconSize: 29,
        borderRadius: 11,
      ),
    );

    final badgeWidget = badge.isEmpty
        ? null
        : comingSoon
        ? ComingSoonPill(label: badge, radius: 7, vertical: 3, fontSize: 10.5)
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: c.brandAccentSoft,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              badge,
              style: text.labelSmall?.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: c.brandAccent,
              ),
            ),
          );

    final title = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: text.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
    );
    Widget sub(int lines) => Opacity(
      opacity: dim,
      child: Text(
        subtitle,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        style: text.bodySmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.25,
          color: c.textSecondary,
        ),
      ),
    );

    final Widget content;
    if (wide) {
      // 84px: title (+ badge inline) and one subtitle line, icon centred on the right.
      content = Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: title),
                    if (badgeWidget != null) ...[
                      const SizedBox(width: 8),
                      badgeWidget,
                    ],
                  ],
                ),
                if (subtitle.isNotEmpty) ...[const SizedBox(height: 2), sub(1)],
              ],
            ),
          ),
          const SizedBox(width: PrilaSpace.md),
          icon,
        ],
      );
    } else {
      content = Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                if (subtitle.isNotEmpty) ...[const SizedBox(height: 2), sub(1)],
              ],
            ),
          ),
          if (badgeWidget != null)
            // Leaves 8px clear of the 42px icon; long labels shrink instead of colliding.
            Positioned(
              bottom: 0,
              left: 0,
              right: 50,
              child: Align(
                alignment: Alignment.bottomLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: badgeWidget,
                ),
              ),
            ),
          Positioned(bottom: 0, right: 0, child: icon),
        ],
      );
    }

    return Semantics(
      button: true,
      label: comingSoon ? '$label, $badge' : label,
      excludeSemantics: true,
      child: SizedBox(
        height: wide ? wideHeight : tallHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bgPrimary,
            borderRadius: radius,
            border: Border.all(color: c.borderNav),
            boxShadow: c.cardShadow,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: Padding(
                padding: wide
                    ? const EdgeInsets.fromLTRB(12, 10, 12, 10)
                    : const EdgeInsets.fromLTRB(12, 11, 10, 10),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// High-priority banner: solid dark with white text.
class _ActiveRideCard extends StatelessWidget {
  const _ActiveRideCard({required this.serviceType, required this.onTap});
  final String serviceType;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    return Material(
      color: c.brandDark,
      borderRadius: BorderRadius.circular(PrilaRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(PrilaSpace.lg),
          child: Row(
            children: [
              Icon(serviceIcon(serviceType), color: c.textOnDark, size: 26),
              const SizedBox(width: PrilaSpace.md + 2),
              Expanded(
                child: Text(
                  l10n.activeRideBanner,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: c.textOnDark),
                ),
              ),
              Icon(LucideIcons.chevronRight, color: c.textOnDarkMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationOffChip extends StatelessWidget {
  const _LocationOffChip({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final t = Theme.of(context).textTheme;
    // Amber warning tint so it reads as an action to take, not as part of the search bar.
    final fill = c.warnSoft;
    final accent = c.warnAccent;
    final ink = c.textPrimary;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: StadiumBorder(side: BorderSide(color: accent.withValues(alpha: 0.45))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.locateOff, color: accent, size: 18),
                  const SizedBox(width: PrilaSpace.sm),
                  Flexible(child: Text(text, style: t.labelLarge?.copyWith(color: ink))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      padding: const EdgeInsets.all(PrilaSpace.md + 2),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(PrilaRadius.button),
        border: Border.all(color: c.borderDefault),
      ),
      child: Row(
        children: [
          Icon(icon, color: c.textSecondary, size: 20),
          const SizedBox(width: PrilaSpace.md),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
