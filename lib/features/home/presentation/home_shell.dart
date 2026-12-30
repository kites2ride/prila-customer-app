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
import 'package:customer/features/home/presentation/book_flow.dart';
import 'package:customer/features/home/presentation/coming_soon_sheet.dart';
import 'package:customer/features/home/presentation/home_coupon_ticket.dart';
import 'package:customer/core/ui/promo_ticket_bar.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/features/home/application/promo_dismissals.dart';
import 'package:customer/features/home/presentation/home_promo_banner.dart';
import 'package:customer/features/profile/data/account_profile.dart'
    show accountProfileProvider;
import 'package:customer/features/student/application/student_prompt.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/animated_search_border.dart';
import 'package:customer/features/home/presentation/recent_destinations_card.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';
import 'package:customer/core/widgets/prila_app_header.dart';
import 'package:customer/core/widgets/prila_bottom_nav.dart';
import 'package:customer/core/widgets/rotating_hint.dart';
import 'package:customer/core/widgets/prila_map.dart';
import 'package:customer/core/widgets/dynamic_ad_banner.dart';
import 'package:customer/core/widgets/empty_error_states.dart' show SkeletonBox;
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/ads/domain/ad_banner.dart';
import 'package:customer/features/account/presentation/account_actions.dart';
import 'package:customer/features/account/presentation/account_tab.dart';
import 'package:customer/features/settings/application/shortcut_launcher.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/home/application/current_area.dart';
import 'package:customer/features/home/application/home_tab_request.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/features/push/push_bootstrap.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/wallet/presentation/wallet_tab.dart';
import 'package:customer/features/rides/presentation/ride_history_tab.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:customer/core/widgets/location_status_banner.dart';
import 'package:customer/services/location_status_controller.dart';
import 'package:permission_handler/permission_handler.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  var _index = 0;

  /// A launcher shortcut / quick action waiting for Home (cold start, or arrived before sign-in).
  Future<void> _resumeShortcut() async {
    final target = ref.read(pendingShortcutProvider);
    if (target == null) return;
    ref.read(pendingShortcutProvider.notifier).state = null;
    final plan = await ref.read(shortcutLauncherProvider).resolve(target);
    if (!mounted) return;
    if (plan.openRidesTab) {
      setState(() => _index = 1);
      return;
    }
    if (plan.placeMissing) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).shortcutPlaceGone)),
      );
    }
    if (plan.route != null) context.push(plan.route!);
  }

  /// Applies a pending [homeTabRequestProvider] request (promo banner / push / inbox), then clears it.
  void _applyTabRequest(int? tab) {
    if (tab == null) return;
    if (tab >= 0 && tab <= HomeTabs.account && tab != _index) {
      setState(() => _index = tab);
    }
    Future.microtask(() {
      if (mounted) ref.read(homeTabRequestProvider.notifier).state = null;
    });
  }

  @override
  void initState() {
    super.initState();
    // A push tap can set the request before this shell exists (cold start / go('/home')).
    final pendingTab = ref.read(homeTabRequestProvider);
    if (pendingTab != null && pendingTab >= 0 && pendingTab <= HomeTabs.account) {
      _index = pendingTab;
      Future.microtask(() {
        if (mounted) ref.read(homeTabRequestProvider.notifier).state = null;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _resumeShortcut());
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
    ref.listen<ShortcutTarget?>(pendingShortcutProvider, (_, next) {
      if (next != null) _resumeShortcut();
    });
    ref.listen<int?>(homeTabRequestProvider, (_, next) => _applyTabRequest(next));
    final pages = [
      const _HomeTab(),
      const RideHistoryTab(),
      const WalletTab(),
      AccountTab(onSelectTab: (i) => setState(() => _index = i)),
    ];
    final labels = [l10n.homeTitle, l10n.ridesTab, l10n.wallet, l10n.account];
    final bg = context.prilaColors.bgScreen;
    // Tabs stay alive (IndexedStack); switching plays a short fade-through (170 ms, instant with reduce-motion).
    final body = PrilaFadeThroughIndexedStack(index: _index, fillColor: bg, children: pages);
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
  /// Derived from the silent location controller; never triggers prompts by itself.
  bool get _locationOff => ref.read(locationStatusProvider).hasIssue;
  var _locating =
      false; // spinner + "Finding your location…" in the pickup header

  /// Promo banner CTA: tab links (`prila://rides` / `prila://wallet`) switch the shell's tab; Offers
  /// open Coupons, or the Wallet tab when coupons are switched off.
  void _runPromoAction(AccountAction action) {
    void selectTab(int i) => ref.read(homeTabRequestProvider.notifier).state = i;
    if (action.type == AccountActionType.route &&
        action.value == '/coupons' &&
        !ref.read(couponsEnabledProvider)) {
      selectTab(HomeTabs.wallet);
      return;
    }
    runAccountAction(context, action, onSelectTab: selectTab);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(serviceConfigProvider.notifier).refresh(); // Home load
      _maybeShowStudentPrompt();
      _refreshFix(); // silent: no dialog, no Settings
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  var _studentPromptChecked = false;

  /// Age-triggered College ID sheet. Runs on Home load, which is also where the DOB save lands.
  Future<void> _maybeShowStudentPrompt() async {
    if (_studentPromptChecked) return;
    _studentPromptChecked = true;
    final profile = await ref.read(accountProfileProvider.future);
    final cfg = ref.read(bootstrapProvider).valueOrNull;
    if (!mounted || profile == null || cfg == null) return;
    final dismissals = await StudentPromptStore.load();
    if (!mounted) return;
    final show = shouldShowStudentPrompt(
      enabled: cfg.studentOffersEnabled,
      maxAge: cfg.studentPromptMaxAge,
      dob: profile.dob,
      studentStatus: profile.studentStatus,
      dismissals: dismissals,
      now: DateTime.now(),
    );
    if (show) await showStudentPromptSheet(context);
  }

  /// Back to foreground: refresh data silently. Location problems only show the in-app banner.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref
          .read(serviceConfigProvider.notifier)
          .refresh(); // admin toggles apply without a restart
      ref.invalidate(
        accountProfileProvider,
      ); // pick up server-side changes (e.g. student approval)
      ref
          .read(rideSessionProvider.notifier)
          .resync(); // a ride cancelled / finished while away clears at once
    }
  }

  /// Silent pickup refresh when location works; nothing is launched.
  Future<void> _refreshFix() async {
    if (!mounted || _locationOff) return;
    await _onEnabled();
  }

  /// Location is on: lock the GPS fix, resolve the address, refresh the service area.
  Future<void> _onEnabled() async {
    if (!mounted) return;
    setState(() => _locating = true);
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
    ref
        .read(bookingDraftProvider.notifier)
        .start(
          serviceType: service.type,
          serviceName: service.name,
          drop: drop,
          resetPickup: drop != null,
        );
    // A recent place is a one-tap trip: open the vehicle / fare screen INSTANTLY. It resolves the
    // rider's current location itself (behind its loading state) and re-checks the service on entry.
    if (drop != null) {
      context.push('/book/confirm', extra: 'recent');
      return;
    }
    // Search opens on the same frame as the tap; the freshness check runs behind it and only brings
    // the rider back (with the Coming Soon sheet) if ops switched the service off meanwhile.
    await openSearchThenVerify(
      router: GoRouter.of(context),
      location: '/book',
      fresh: () => _fresh(service.type),
      isActive: () => mounted,
      onComingSoon: (s) {
        if (mounted) _showComingSoon(s);
      },
    );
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
    // The session keeps a finished ride after polling stops (the tracking screen needs it): only a live ride is a banner.
    final session = ref.watch(rideSessionProvider).valueOrNull;
    final active =
        session != null &&
            !kTerminalRideStatuses.contains(session['status'] as String?)
        ? session
        : null;
    // Fresh answer if we have it; otherwise the copy saved on this device; otherwise nothing yet.
    final mine =
        ref.watch(myPlacesProvider).valueOrNull ??
        ref.watch(cachedMyPlacesProvider).valueOrNull ??
        const MyPlaces();
    // Brand-new riders (no past trip) get no card; others see their latest 2 destinations.
    final recents = recentTrips(mine.recents);
    final flags = cfg?.flags ?? {};

    ref.watch(locationStatusProvider.select((s) => s.issue)); // rebuild on banner changes
    ref.listen<int>(locationStatusProvider.select((s) => s.recoveries), (_, _) {
      _onEnabled(); // returned from Settings with GPS on: refresh the pickup fix once
    });
    final area = ref.watch(currentAreaProvider).valueOrNull;
    // Live promo with a title or an image, not capped on this phone (once / daily / weekly), and the saved
    // dismissals are read (so a capped promo never flashes in and back out).
    ref.watch(promoDismissalsProvider);
    final dismissals = ref.read(promoDismissalsProvider.notifier);
    final promoKey = cfg?.promoKey;
    final promoVisible =
        cfg != null &&
        cfg.promoHasContent &&
        promoKey != null &&
        !dismissals.loading &&
        !dismissals.isHidden(promoKey, cfg.promoFrequency);

    final header = <Widget>[
      PrilaAppHeader(
        pickupLabel: l10n.pickupFrom,
        address: area ??
            (_locationOff ? l10n.setPickupLocation : l10n.currentLocation),
        loading: _locating,
        loadingLabel: l10n.findingLocation,
        onAddressTap: primary == null ? null : _editPickup,
        bellBadge:
            (ref.watch(unreadNotificationsProvider).valueOrNull ?? 0) > 0,
        onBell: () async {
          await context.push('/notifications');
          ref.invalidate(unreadNotificationsProvider);
        },
      ),
      // Cards that come and go slide open / closed (fade + size) instead of snapping the page.
      _Reveal(
        gap: 12,
        child: _locationOff && active == null
            ? const LocationStatusBanner()
            : null,
      ),
      _Reveal(
        gap: 16,
        child: active == null
            ? null
            : _ActiveRideCard(
                serviceType: active['serviceType']?.toString() ?? 'bike',
                onTap: () {
                  final id = active['id'] as String?;
                  if (id != null) context.push('/ride/$id');
                },
              ),
      ),
      _Reveal(
        gap: 16,
        child: cfg?.inServiceArea == false && cfg?.serviceAreaMessage != null
            ? _Notice(
                icon: LucideIcons.mapPinOff,
                text: cfg!.serviceAreaMessage!,
              )
            : null,
      ),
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
      _Reveal(
        gap: 12,
        child: recents.isEmpty
            ? null
            : RecentDestinationsCard(
                places: recents,
                onTap: (p) => _book(primary, drop: p),
              ),
      ),
      // Sponsored: always below the destination input and saved/recent places, never above.
      const DynamicAdBanner(slot: AdSlot.homeBanner),
      const SizedBox(height: 16),
      // Same-footprint skeleton until the visibility config is in, then a cross-fade (no pop-in).
      _Swap(
        child: servicesReady
            ? _ServiceGrid(
                key: const ValueKey('service-grid'),
                services: services,
                hadServices: _services(cfg).isNotEmpty,
                onTap: _onServiceTap,
              )
            : const _ServiceGridSkeleton(key: ValueKey('service-grid-skeleton')),
      ),
      _Reveal(
        gap: 16,
        child: promoVisible
            ? HomePromoBanner(
                key: ValueKey('promo-$promoKey'),
                title: cfg.promoTitle?.trim() ?? '',
                subtitle: cfg.promoBody?.trim() ?? '',
                imageUrl: cfg.promoImageUrl,
                cta: cfg.promoCta ?? l10n.apply,
                onTap: cfg.promoAction == null
                    ? null
                    : () {
                        dismissals.acted(promoKey, cfg.promoFrequency);
                        _runPromoAction(cfg.promoAction!);
                      },
                onDismiss: () => dismissals.dismiss(promoKey, cfg.promoFrequency),
              )
            : null,
      ),
    ];

    final studentOn = cfg?.studentOffersEnabled ?? true;
    // Coupons: a slim floating ticket (couponsEnabled + offers + not dismissed) replaces the big cards.
    final ticketOn = HomeCouponTicket.visible(ref, hideStudent: studentOn && flags['student_coupon'] == true);
    final studentChip = studentOn && flags['student_coupon'] == true;
    final secondary = <Widget>[
      if (studentChip || flags['prila_shakti'] == true)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (studentChip)
              Chip(label: Text(l10n.studentCoupon)),
            if (flags['prila_shakti'] == true)
              Chip(label: Text(l10n.prilaShakti)),
          ],
        ),
    ];

    // Tablets / landscape: two columns (book on the left, places & offers on the right).
    final twoColumns = context.isExpanded;
    final list = SafeArea(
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
            context.navBottomSpace + (ticketOn ? PromoTicketBar.height + 12 : 0),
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
    final studentTicket = studentOn && flags['student_coupon'] == true;
    final bottom = MediaQuery.paddingOf(context).bottom + 11; // 11 above the floating nav
    return Stack(
      children: [
        list,
        Positioned(
          left: 24,
          right: 24,
          bottom: bottom,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 48),
              child: HomeCouponTicket(hideStudent: studentTicket),
            ),
          ),
        ),
      ],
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

/// Recent place: 12px vertical padding, bold name + muted one-line area.
/// 2-column compact service cards (4 on wide screens), 94px tall, 12px gaps. Subtitle / badge come
/// from the server when sent, otherwise the app's per-type defaults.
///
/// Layout adapts to how many services are visible: 4 = grid, 3 = two tiles + one full-width tile,
/// 2 = side by side, 1 = one full-width tile, 0 = a flat "unavailable" card. Coming Soon tiles
/// stay in place, muted, with a "Coming Soon" pill instead of the promo badge.
class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({
    super.key,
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

/// Placeholder with the service grid's usual footprint (two tall cards side by side), shown until
/// the visibility config is in so the grid fades in place instead of pushing the page down.
class _ServiceGridSkeleton extends StatelessWidget {
  const _ServiceGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: Row(
        children: [
          Expanded(
            child: SkeletonBox(
              height: _ServiceTileCard.tallHeight,
              radius: PrilaRadius.card,
            ),
          ),
          SizedBox(width: PrilaSpace.md),
          Expanded(
            child: SkeletonBox(
              height: _ServiceTileCard.tallHeight,
              radius: PrilaRadius.card,
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated slot for a Home card that may or may not be there ([child] null = nothing, no gap).
/// It opens / closes with a short fade + size change (PrilaMotion), so the content below glides
/// instead of jumping. Reduce-motion (or tests) = instant, exactly like a plain `if`.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.gap, required this.child});

  /// Space above the card while it is shown.
  final double gap;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final card = child;
    final duration = PrilaMotion.reduced(context)
        ? Duration.zero
        : PrilaMotion.normal;
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: PrilaMotion.curve,
      switchOutCurve: PrilaMotion.curve,
      // Fade and height move together, both on the way in and on the way out.
      transitionBuilder: (w, animation) => FadeTransition(
        opacity: animation,
        child: SizeTransition(
          sizeFactor: animation,
          alignment: Alignment.topCenter,
          child: w,
        ),
      ),
      layoutBuilder: (current, previous) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...previous, ?current],
      ),
      child: card == null
          ? const SizedBox.shrink(key: ValueKey('reveal-empty'))
          : Column(
              key: const ValueKey('reveal-shown'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [SizedBox(height: gap), card],
            ),
    );
  }
}

/// Cross-fades between children (by key / type) in place, top-aligned. No AnimatedSize here: the
/// service grid lays out through a LayoutBuilder, which must not sit under a RenderAnimatedSize.
/// The skeleton has the grid's usual footprint, so the swap does not move the page.
class _Swap extends StatelessWidget {
  const _Swap({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Loading → loaded: short cross-fade (180 ms).
    final duration = PrilaMotion.reduced(context)
        ? Duration.zero
        : AppMotion.swap;
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: child,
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
      style: text.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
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
          child: PrilaPressable(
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
              const PrilaPulseDot(), // live: the ride is running right now
              const SizedBox(width: PrilaSpace.sm),
              Icon(LucideIcons.chevronRight, color: c.textOnDarkMuted),
            ],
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
