import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/config/service_copy.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/animated_search_border.dart';
import 'package:customer/features/home/presentation/recent_destinations_card.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';
import 'package:customer/core/widgets/prila_app_header.dart';
import 'package:customer/core/widgets/prila_bottom_nav.dart';
import 'package:customer/core/widgets/rotating_hint.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(rideSessionProvider.notifier).refreshActive();
      await bootstrapPush(ref);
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

class _HomeTabState extends ConsumerState<_HomeTab> {
  @override
  void initState() {
    super.initState();
    // Ask the server whether the rider is inside the service area (display hint only).
    // No permission prompt here: onboarding already asked; search asks again if needed.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final loc = await ref
          .read(locationServiceProvider)
          .current(request: false);
      if (loc is LocationOk && mounted) {
        await ref
            .read(bootstrapProvider.notifier)
            .refresh(lat: loc.position.latitude, lng: loc.position.longitude);
      }
    });
  }

  List<ServiceTile> _services(BootstrapConfig? cfg) =>
      [...(cfg?.services ?? const <ServiceTile>[])]
        ..sort((a, b) => a.order.compareTo(b.order));

  void _book(ServiceTile? service, {PlacePoint? drop}) {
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
    // rider's current location itself (behind its loading state), so there is no wait on Home.
    if (drop != null) {
      context.push('/book/confirm', extra: 'recent');
    } else {
      context.push('/book');
    }
  }

  /// Tap on the "Pickup from" address: open search focused on the pickup field.
  void _editPickup() {
    final services = _services(ref.read(bootstrapProvider).valueOrNull);
    if (services.isEmpty) return;
    final svc = services.first;
    ref
        .read(bookingDraftProvider.notifier)
        .start(serviceType: svc.type, serviceName: svc.name);
    context.push('/book?focus=pickup');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cfg = ref.watch(bootstrapProvider).valueOrNull;
    final services = _services(cfg);
    final primary = services.isEmpty ? null : services.first;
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
        address: area ?? l10n.currentLocation,
        onAddressTap: primary == null ? null : _editPickup,
        onBell: () => context.push('/notifications'),
      ),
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
      _ServiceGrid(services: services, onTap: _book),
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
          await ref.read(rideSessionProvider.notifier).refreshActive();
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
class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({required this.services, required this.onTap});
  final List<ServiceTile> services;
  final void Function(ServiceTile) onTap;

  String _subtitle(AppLocalizations l10n, String lang, ServiceTile s) =>
      serviceSubtitle(l10n, lang, s);

  String _badge(AppLocalizations l10n, String lang, ServiceTile s) {
    final fromServer = s.badge.resolve(lang);
    if (fromServer.isNotEmpty) return fromServer;
    return s.type == 'bike' ? l10n.badgeFastest : '';
  }

  @override
  Widget build(BuildContext context) {
    if (services.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return LayoutBuilder(
      builder: (context, c) {
        const gap = PrilaSpace.md;
        final cols = c.maxWidth >= 640 ? 4 : 2;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in services)
              SizedBox(
                width: w,
                child: _ServiceTileCard(
                  type: s.type,
                  label: s.name,
                  subtitle: _subtitle(l10n, lang, s),
                  badge: _badge(l10n, lang, s),
                  onTap: () => onTap(s),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Left: name (+ tiny badge) and muted subtitle. Bottom-right: 48px solid pastel tile.
/// White card, 16px radius, 1px hairline border and a barely-there shadow. ~94px tall.
class _ServiceTileCard extends StatelessWidget {
  const _ServiceTileCard({
    required this.type,
    required this.label,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });
  final String type;
  final String label;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(PrilaRadius.card);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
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
              padding: const EdgeInsets.all(14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 66),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Padding(
                            padding: const EdgeInsets.only(right: 54),
                            child: Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                        if (badge.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: c.brandAccentSoft,
                              borderRadius: BorderRadius.circular(
                                PrilaRadius.chip,
                              ),
                            ),
                            child: Text(
                              badge,
                              style: text.labelSmall?.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: c.brandAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: PrilaVehicleIcon.fromString(
                        type,
                        boxSize: 50,
                        iconSize: 34,
                      ),
                    ),
                  ],
                ),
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
