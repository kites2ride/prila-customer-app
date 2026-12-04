import 'dart:math';
import 'package:customer/features/rides/domain/trip_format.dart';

import 'package:flutter/material.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/features/rides/domain/ride_view.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/config/service_config.dart';
import 'package:customer/core/config/service_copy.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';
import 'package:customer/core/maps/geo.dart';
import 'package:customer/core/maps/vehicle_marker_factory.dart';
import 'package:customer/core/maps/ring_pin.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/out_of_service_state.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/prila_map.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/booking/domain/fare_reasons.dart';
import 'package:customer/features/home/application/current_area.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/application/nearby_pilots_poller.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/l10n/app_localizations.dart';

/// quote_ready: route on the map + a server fare for EVERY service + one "Book" button.
/// Fares and route always come from the server (never computed in the app): one estimate per
/// service is requested in parallel, the backend caches the route so Google is not called per row.
class ConfirmRidePage extends ConsumerStatefulWidget {
  const ConfirmRidePage({super.key, this.fromRecent = false, this.initialEstimate});

  /// Estimate already fetched by Search for the selected service (skips that one re-request).
  final Map<String, dynamic>? initialEstimate;

  /// Opened by tapping a recent place on Home (there is no search screen underneath to pop back to).
  final bool fromRecent;

  @override
  ConsumerState<ConfirmRidePage> createState() => _ConfirmRidePageState();
}

sealed class _QuoteState {
  const _QuoteState();
}

class _Loading extends _QuoteState {
  const _Loading();
}

class _Ready extends _QuoteState {
  const _Ready(this.quote);
  final Map<String, dynamic> quote;
}

class _OutOfArea extends _QuoteState {
  const _OutOfArea(this.message);
  final String message;
}

class _Failed extends _QuoteState {
  const _Failed(this.message, {this.offline = false});
  final String message;
  final bool offline;
}

class _ConfirmRidePageState extends ConsumerState<ConfirmRidePage>
    with SingleTickerProviderStateMixin {
  /// Fixed pieces of the bottom sheet, used to dock the floating map buttons right above it.
  static const _footerH = 124.0;

  GoogleMapController? _map;
  final _quotes = <String, _QuoteState>{}; // by service type
  var _booking = false;
  var _shakti = false;
  var _payAt = PayAt.parcelDefault;
  final _couponCtrl = TextEditingController();
  var _req = 0;
  String? _seedType; // service whose quote came from Search; skipped once by _estimate

  /// Idle vehicles of the selected service around the pickup (never other services').
  late final AnimatedVehicleMarkerController _vehicles =
      AnimatedVehicleMarkerController(
        vsync: this,
        onChanged: () {
          if (mounted) setState(() {});
        },
      );
  late final NearbyPilotsPoller _nearby = NearbyPilotsPoller(
    fetch: (lat, lng, type) async {
      final r = await ref
          .read(nearbyPilotsRepositoryProvider)
          .nearbyWithShakti(lat: lat, lng: lng, serviceType: type);
      if (mounted) ref.read(shaktiNearbyCountProvider.notifier).state = r.$2;
      return r.$1;
    },
    onResult: (pilots) {
      if (mounted) _vehicles.update(pilots);
    },
  );
  var _iconsReady = false;

  _QuoteState _stateOf(String type) => _quotes[type] ?? const _Loading();

  @override
  void initState() {
    super.initState();
    // A promo code saved in Wallet is pre-filled; the server validates it with the estimate.
    _couponCtrl.text = ref.read(pendingCouponProvider) ?? '';
    // Shakti is per ride and OFF unless the rider just tapped "Try Shakti Again".
    _shakti = ref.read(shaktiRequestProvider);
    ref.read(shaktiRequestProvider.notifier).state = false;
    final seed = widget.initialEstimate;
    if (seed != null) {
      _seedType = ref.read(bookingDraftProvider).serviceType;
      _quotes[_seedType!] = _Ready(seed);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // A stale phone may still list a service ops just hid: refresh first, then price what's left.
      try {
        await ref
            .read(serviceConfigProvider.notifier)
            .refresh()
            .timeout(const Duration(milliseconds: 1200));
      } catch (_) {}
      if (!mounted || !_reconcileServices()) return;
      _estimate();
    });
  }

  /// Keeps the picker honest when ops hide / "Coming Soon" a service: the selection moves to one
  /// that is still bookable. Returns false (and leaves the screen) when none are left.
  bool _reconcileServices() {
    if (!mounted) return false;
    final d = ref.read(bookingDraftProvider);
    final rows = _services(d);
    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).servicesUnavailable)),
      );
      if (context.canPop()) context.pop();
      return false;
    }
    if (!rows.any((s) => s.type == d.serviceType)) {
      final first = rows.first;
      ref.read(bookingDraftProvider.notifier).setService(first.type, first.name);
      _syncNearby(serviceChanged: true);
    }
    return true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Draw all four vehicle icons once, so switching service later is instant.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    VehicleMarkerFactory.preload(dpr).then((_) {
      if (mounted && !_iconsReady) setState(() => _iconsReady = true);
    }, onError: (_) {});
  }

  /// (Re)starts the nearby-vehicle poll for the selected service. [serviceChanged] drops the old
  /// service's vehicles at once so they never linger while the new list loads.
  void _syncNearby({bool serviceChanged = false}) {
    final d = ref.read(bookingDraftProvider);
    final pickup = d.pickup;
    if (pickup == null) return;
    if (serviceChanged) _vehicles.clear();
    _nearby.start(pickup.latLng, d.serviceType);
  }

  @override
  void dispose() {
    _nearby.stop();
    _vehicles.dispose();
    _couponCtrl.dispose();
    super.dispose();
  }

  /// Recent-place tap opens this screen at once with no pickup yet: use the rider's GPS (a recent fix is
  /// near-instant) and the home header's already-loaded address, so nothing waits on a geocode call.
  /// false → no GPS fix (off / denied / no signal): hand over to the search page, which owns those prompts.
  Future<bool> _resolveCurrentPickup() async {
    final loc = await ref.read(locationServiceProvider).current();
    if (!mounted || loc is! LocationOk) return false;
    final area = stripPlusCode(ref.read(currentAreaProvider).valueOrNull ?? '');
    ref
        .read(bookingDraftProvider.notifier)
        .setPoint(
          TripEnd.pickup,
          PlacePoint(
            name: area.isNotEmpty
                ? area.split(',').first.trim()
                : AppLocalizations.of(context).currentLocation,
            address: area,
            lat: loc.position.latitude,
            lng: loc.position.longitude,
          ),
          isCurrentLocation: true,
        );
    return true;
  }

  List<ServiceTile> _services(BookingDraft d) {
    final cfg = ref.read(bootstrapProvider).valueOrNull;
    final list = [...(cfg?.services ?? const <ServiceTile>[])]
      ..sort((a, b) => a.order.compareTo(b.order));
    // If the server sent none, show the chosen one so the screen is never empty.
    if (list.isEmpty) {
      return [ServiceTile(type: d.serviceType, name: d.serviceName, order: 0)];
    }
    // Only services riders can book right now: hidden and Coming Soon ones are not offered.
    return [
      for (final s in applyServiceConfig(list, ref.read(serviceConfigProvider).services))
        if (!s.comingSoon) s.tile,
    ];
  }

  /// Fetches a quote for [only] (retry of one row) or for every service at once.
  Future<void> _estimate({String? only}) async {
    var d = ref.read(bookingDraftProvider);
    if (d.pickup == null && d.drop != null) {
      if (!await _resolveCurrentPickup()) {
        if (mounted) context.pushReplacement('/book');
        return;
      }
      if (!mounted) return;
      d = ref.read(bookingDraftProvider);
      _fit(); // frame pickup + drop now, without waiting for the fare/route response
    }
    if (!d.routeReady) {
      if (mounted) context.pop();
      return;
    }
    _syncNearby();
    final seeded = only == null ? _seedType : null;
    if (only == null) _seedType = null; // later refreshes re-request everything
    final types = only != null
        ? [only]
        : _services(d)
              .map((s) => s.type)
              .where((t) => t != seeded || _quotes[t] is! _Ready)
              .toList();
    final req = only == null ? ++_req : _req;
    setState(() {
      for (final t in types) {
        _quotes[t] = const _Loading();
      }
    });
    final coupon = _couponCtrl.text.trim().isEmpty
        ? null
        : _couponCtrl.text.trim();
    await Future.wait(
      types.map((t) async {
        try {
          final q = await ref
              .read(rideRepositoryProvider)
              .estimate(
                serviceType: t,
                pickupLat: d.pickup!.lat,
                pickupLng: d.pickup!.lng,
                pickupName: d.pickup!.name,
                pickupAddress: d.pickup!.address,
                dropLat: d.drop!.lat,
                dropLng: d.drop!.lng,
                dropName: d.drop!.name,
                dropAddress: d.drop!.address,
                couponCode: coupon,
                shakti: _shakti,
              );
          if (!mounted || req != _req) return; // a newer round is in flight
          setState(() => _quotes[t] = _Ready(q));
          _fit();
        } catch (e) {
          if (!mounted || req != _req) return;
          final l10n = AppLocalizations.of(context);
          setState(() {
            _quotes[t] = e is AppFailure && e.code == OutOfServiceState.code
                ? _OutOfArea(e.message)
                : _Failed(
                    e is NetworkFailure
                        ? l10n.noInternet
                        : (e is AppFailure ? e.message : l10n.errorGeneric),
                    offline: e is NetworkFailure,
                  );
          });
        }
      }),
    );
  }

  Future<void> _book() async {
    final type = ref.read(bookingDraftProvider).serviceType;
    final s = _stateOf(type);
    if (s is! _Ready || _booking) return;
    final quoteId = s.quote['quoteId'] as String?;
    if (quoteId == null) return;
    setState(() => _booking = true);
    try {
      final ride = await ref
          .read(rideRepositoryProvider)
          .book(
            quoteId: quoteId,
            // One key per quote: double taps / retries can never create two rides.
            idempotencyKey: 'book-$quoteId',
            payAt: type == 'parcel' ? _payAt.json : null,
          );
      final id = ride['id'] as String?;
      ref.read(pendingCouponProvider.notifier).state = null;
      await ref.read(rideSessionProvider.notifier).refreshActive();
      ref.invalidate(myPlacesProvider);
      if (id != null && mounted) context.go('/ride/$id');
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (e is AppFailure &&
          (e.code == 'SERVICE_UNAVAILABLE' || e.code == 'SERVICE_COMING_SOON')) {
        // Ops turned this service off after the quote: say so, then drop it from the picker.
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        await ref.read(serviceConfigProvider.notifier).refresh();
        _reconcileServices();
      } else if (e is AppFailure && e.code == OutOfServiceState.code) {
        setState(() => _quotes[type] = _OutOfArea(e.message));
      } else if (e is AppFailure &&
          (e.code == 'QUOTE_EXPIRED' || e.code == 'QUOTE_USED')) {
        await _estimate(); // fares may have changed — show the fresh ones, rider taps again
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is NetworkFailure
                  ? l10n.noInternet
                  : (e is AppFailure ? e.message : l10n.errorGeneric),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  List<LatLng> _routePoints() {
    final d = ref.read(bookingDraftProvider);
    String? poly(_QuoteState s) => s is _Ready
        ? ((s.quote['route'] as Map?)?['polyline'] as String?)
        : null;
    var enc = poly(_stateOf(d.serviceType));
    // The selected service has no route yet: any other service's route is the same road.
    enc ??= _quotes.values.map(poly).whereType<String>().firstOrNull;
    final pts = enc != null && enc.isNotEmpty
        ? Geo.decodePolyline(enc)
        : const <LatLng>[];
    if (pts.length >= 2) return pts;
    return [
      if (d.pickup != null) d.pickup!.latLng,
      if (d.drop != null) d.drop!.latLng,
    ];
  }

  Future<void> _fit() async {
    final pts = _routePoints();
    if (_map == null || pts.length < 2) return;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    try {
      await _map!.animateCamera(
        CameraUpdate.newLatLngBounds(_withMargin(Geo.bounds(pts)), 40),
      );
    } catch (_) {
      // map not laid out yet — onMapCreated will fit again
    }
  }

  /// Breathing room around the route: 35% of its width on each side, 25% of its height, with a floor
  /// so a very short trip never zooms to street level. Pins and their pills stay off the screen edges.
  LatLngBounds _withMargin(LatLngBounds b) {
    final dLat = max(
      (b.northeast.latitude - b.southwest.latitude).abs(),
      0.002,
    );
    final dLng = max(
      (b.northeast.longitude - b.southwest.longitude).abs(),
      0.003,
    );
    return LatLngBounds(
      southwest: LatLng(
        b.southwest.latitude - dLat * 0.25,
        b.southwest.longitude - dLng * 0.35,
      ),
      northeast: LatLng(
        b.northeast.latitude + dLat * 0.25,
        b.northeast.longitude + dLng * 0.35,
      ),
    );
  }

  /// Pickup / drop label tap. From Search: go back to it (it keeps both fields). From a recent place
  /// there is no search underneath, so open search focused on that end instead.
  void _edit(TripEnd end) {
    if (widget.fromRecent) {
      context.pushReplacement('/book?focus=${end.name}');
    } else {
      context.pop();
    }
  }

  void _openPayment() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final pref = ref.watch(paymentPrefProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                PrilaSpace.lg,
                0,
                PrilaSpace.lg,
                PrilaSpace.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.paymentMethodLabel,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: PrilaSpace.md),
                  _ChoiceTile(
                    icon: LucideIcons.banknote,
                    title: l10n.cash,
                    selected: pref == PaymentPref.cash,
                    onTap: () {
                      ref
                          .read(paymentPrefProvider.notifier)
                          .set(PaymentPref.cash);
                      Navigator.of(ctx).pop();
                    },
                  ),
                  const SizedBox(height: PrilaSpace.sm),
                  _ChoiceTile(
                    icon: LucideIcons.qrCode,
                    title: l10n.upiScanPay,
                    hint: l10n.upiScanPayHint,
                    selected: pref == PaymentPref.upi,
                    onTap: () {
                      ref
                          .read(paymentPrefProvider.notifier)
                          .set(PaymentPref.upi);
                      Navigator.of(ctx).pop();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openOffers() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _OffersSheet(
        couponsEnabled:
            ref.read(bootstrapProvider).valueOrNull?.flags['coupons'] == true,
        applied: _couponCtrl.text.trim(),
        onApply: (code) {
          _couponCtrl.text = code ?? '';
          ref.read(pendingCouponProvider.notifier).state = code;
          Navigator.of(ctx).pop();
          _estimate(); // the server re-prices every service with the code
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final d = ref.watch(bookingDraftProvider);
    final cfg = ref.watch(bootstrapProvider).valueOrNull;
    final lang = Localizations.localeOf(context).languageCode;
    // Visibility changed while this screen is open (5s poll / resume): drop the service live.
    ref.listen(serviceConfigProvider, (_, _) => _reconcileServices());
    ref.watch(serviceConfigProvider);
    final rows = _services(d);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);

    final dark = Theme.of(context).brightness == Brightness.dark;
    RingPin? ring({required bool isPickup}) => ref
        .watch(
          ringPinProvider(
            RingPinSpec(dpr: dpr, isPickup: isPickup, isDark: dark),
          ),
        )
        .valueOrNull;
    final pickupPin = d.pickup == null ? null : ring(isPickup: true);
    final dropPin = d.drop == null ? null : ring(isPickup: false);

    final route = _routePoints();
    final sel = _stateOf(d.serviceType);
    final googleRoute =
        sel is _Ready &&
        ((sel.quote['route'] as Map?)?['polyline'] as String?)?.isNotEmpty ==
            true;

    final markers = <Marker>{
      ..._vehicles.markers(
        iconFor: (t) => VehicleMarkerFactory.cached(t, dpr),
        zIndex: 0,
      ),
      if (d.pickup != null && pickupPin != null)
        Marker(
          markerId: const MarkerId('pickup'),
          position: d.pickup!.latLng,
          icon: pickupPin.icon,
          anchor: pickupPin.anchor,
          zIndexInt: 2,
          onTap: () => _edit(TripEnd.pickup),
        ),
      if (d.drop != null && dropPin != null)
        Marker(
          markerId: const MarkerId('drop'),
          position: d.drop!.latLng,
          icon: dropPin.icon,
          anchor: dropPin.anchor,
          zIndexInt: 1,
          onTap: () => _edit(TripEnd.drop),
        ),
    };
    final polylines = <Polyline>{
      if (route.length >= 2)
        Polyline(
          polylineId: const PolylineId('route'),
          points: route,
          width: 4,
          color: colors.textPrimary, // #0F172A in light, near-white in dark
          // Straight dashed line = estimate only (Google route unavailable).
          patterns: googleRoute
              ? const []
              : [PatternItem.dash(18), PatternItem.gap(10)],
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
    };

    final fareMap = sel is _Ready
        ? ((sel.quote['fare'] as Map?)?.cast<String, dynamic>() ?? const {})
        : const <String, dynamic>{};
    final hasFareNote = fareReasonsFrom(fareMap).isNotEmpty;
    final flags = cfg?.flags ?? const <String, bool>{};
    final footer = _footerCta(l10n, d, sel);

    // Sheet = handle + (slim fare strip) + vehicle list, then the footer. It hugs its content but is
    // capped at 56% of the screen, so the map always keeps at least 44%.
    final footerH = footer == null ? safe.bottom : _footerH + safe.bottom;
    final blocked = sel is _OutOfArea; // nothing bookable: hide the vehicle list
    final wanted = blocked
        ? 280.0
        : 22 + (hasFareNote ? 34 : 0) + 80 + (rows.length - 1) * 58 + 8;
    final listH = wanted
        .clamp(120.0, max(120.0, screen.height * 0.56 - footerH))
        .toDouble();
    final sheetTop =
        listH + footerH; // distance from the screen bottom to the sheet top
    final fastest = _fastestType(rows);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            bottom: sheetTop - 24,
            child: PrilaMap(
              // Recent-place tap has no pickup yet: open on the drop, not the default city centre.
              initialTarget: d.pickup?.latLng ?? d.drop?.latLng ?? kLaunchCityCenter,
              initialZoom: 14,
              markers: markers,
              polylines: polylines,
              // Top: room for the pills. Bottom: the map also runs 24 under the sheet, so +24 keeps the
              // Google logo and the route clear of the floating buttons.
              padding: EdgeInsets.fromLTRB(48, safe.top + 72, 48, 74 + 24),
              onMapCreated: (c) {
                _map = c;
                _fit();
              },
            ),
          ),
          // Floating controls, docked 12 above the sheet.
          Positioned(
            left: 16,
            bottom: sheetTop + 12,
            child: _MapButton(
              icon: LucideIcons.arrowLeft,
              size: 40,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onTap: () => context.pop(),
            ),
          ),
          Positioned(
            right: 16,
            bottom: sheetTop + 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _MapButton(
                  icon: LucideIcons.locateFixed,
                  size: 40,
                  tooltip: l10n.recenter,
                  onTap: _fit,
                ),
                const SizedBox(height: 8),
                _AddStopPill(
                  label: l10n.addStop,
                  onTap: () => ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(l10n.addStopSoon))),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: PrilaBreakpoints.column + 40,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.bgPrimary,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(PrilaRadius.sheet),
                  ),
                  border: Border(top: BorderSide(color: colors.borderDefault)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: listH,
                      child: Column(
                        children: [
                          Container(
                            width: 36,
                            height: 4,
                            margin: const EdgeInsets.only(top: 8, bottom: 10),
                            decoration: BoxDecoration(
                              color: colors.borderStrong,
                              borderRadius: BorderRadius.circular(
                                PrilaRadius.pill,
                              ),
                            ),
                          ),
                          if (hasFareNote)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                              child: _FareStrip(fare: fareMap),
                            ),
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final svc in blocked ? const <ServiceTile>[] : rows)
                                    _ServiceRow(
                                      type: svc.type,
                                      name: svc.name,
                                      tagline: serviceSubtitle(l10n, lang, svc),
                                      badge: svc.badge.resolve(lang).isNotEmpty
                                          ? svc.badge.resolve(lang)
                                          : (svc.type == fastest
                                                ? l10n.badgeFastest
                                                : ''),
                                      capacity:
                                          (svc.type == 'bike' ||
                                              svc.type == 'auto')
                                          ? svc.capacity
                                          : null,
                                      selected: svc.type == d.serviceType,
                                      state: _stateOf(svc.type),
                                      onTap: svc.type == d.serviceType
                                          ? null
                                          : () {
                                              ref
                                                  .read(
                                                    bookingDraftProvider
                                                        .notifier,
                                                  )
                                                  .setService(
                                                    svc.type,
                                                    svc.name,
                                                  );
                                              _syncNearby(
                                                serviceChanged: true,
                                              );
                                              if (_stateOf(svc.type)
                                                  is _Failed) {
                                                _estimate(only: svc.type);
                                              }
                                              _fit(); // bike and cab may take different roads
                                            },
                                    ),
                                  _details(context, l10n, d, sel, flags),
                                  const SizedBox(height: PrilaSpace.lg),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (footer != null)
                      _Footer(
                        applied: _appliedCode(sel),
                        upi: ref.watch(paymentPrefProvider) == PaymentPref.upi,
                        onPayment: _openPayment,
                        onOffers: _openOffers,
                        cta: footer,
                      )
                    else
                      SizedBox(height: safe.bottom),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The promo code in effect: only when the server actually discounted this quote.
  String? _appliedCode(_QuoteState s) {
    final code = _couponCtrl.text.trim();
    if (code.isEmpty || s is! _Ready) return null;
    final discount =
        ((s.quote['fare'] as Map?)?['discountPaise'] as num?)?.toInt() ?? 0;
    return discount > 0 ? code.toUpperCase() : null;
  }

  /// The quickest passenger service by the server's trip time; null when it cannot be told apart.
  String? _fastestType(List<ServiceTile> rows) {
    String? best;
    var bestSec = 1 << 30;
    var tie = false;
    var count = 0;
    for (final r in rows) {
      if (r.type != 'bike' && r.type != 'auto') continue;
      final s = _stateOf(r.type);
      if (s is! _Ready) continue;
      final sec = (s.quote['durationSec'] as num?)?.toInt() ?? 0;
      if (sec <= 0) continue;
      count++;
      if (sec < bestSec) {
        bestSec = sec;
        best = r.type;
        tie = false;
      } else if (sec == bestSec) {
        tie = true;
      }
    }
    return count >= 2 && !tie ? best : null;
  }

  /// Main button for the selected service's state (null = nothing to press).
  Widget? _footerCta(AppLocalizations l10n, BookingDraft d, _QuoteState s) {
    return switch (s) {
      _Loading() => PrilaButton(
        pill: true,
        minHeight: 52,
        label: l10n.bookService(d.serviceName),
        onPressed: null,
      ),
      _Ready() => PrilaButton(
        pill: true,
        minHeight: 52,
        label: l10n.bookService(d.serviceName),
        onPressed: _book,
        loading: _booking,
      ),
      _Failed() => PrilaButton(
        pill: true,
        minHeight: 52,
        label: l10n.retry,
        onPressed: () => _estimate(only: d.serviceType),
      ),
      _OutOfArea() => null,
    };
  }

  /// Everything under the vehicle list for the selected service.
  Widget _details(
    BuildContext context,
    AppLocalizations l10n,
    BookingDraft d,
    _QuoteState s,
    Map<String, bool> flags,
  ) {
    final text = Theme.of(context).textTheme;
    final colors = context.prilaColors;
    return switch (s) {
      _Loading() => const SizedBox.shrink(),
      _OutOfArea(:final message) => OutOfServiceState(
        title: l10n.notHereYetTitle,
        message: message,
        actionLabel: l10n.notHereYetAction,
        onAction: () => context.pop(),
      ),
      _Failed(:final message, :final offline) => Container(
        padding: const EdgeInsets.all(PrilaSpace.lg),
        decoration: BoxDecoration(
          color: colors.dropRedSoft,
          borderRadius: BorderRadius.circular(PrilaRadius.card),
        ),
        child: Row(
          children: [
            Icon(
              offline ? LucideIcons.wifiOff : LucideIcons.circleAlert,
              color: colors.dropRed,
              size: 22,
            ),
            const SizedBox(width: PrilaSpace.md),
            Expanded(child: Text(message, style: text.bodyLarge)),
          ],
        ),
      ),
      _Ready(:final quote) => _readyDetails(context, l10n, d, quote, flags),
    };
  }

  Widget _readyDetails(
    BuildContext context,
    AppLocalizations l10n,
    BookingDraft d,
    Map<String, dynamic> quote,
    Map<String, bool> flags,
  ) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (d.serviceType == 'parcel') ...[
          const SizedBox(height: PrilaSpace.lg),
          Text(l10n.whoPays, style: text.titleSmall),
          const SizedBox(height: PrilaSpace.sm),
          Row(
            children: [
              Expanded(
                child: _PayOption(
                  icon: LucideIcons.arrowUpFromLine,
                  title: l10n.payAtPickup,
                  hint: l10n.payAtPickupHint,
                  selected: _payAt == PayAt.pickup,
                  onTap: () => setState(() => _payAt = PayAt.pickup),
                ),
              ),
              const SizedBox(width: PrilaSpace.sm + 2),
              Expanded(
                child: _PayOption(
                  icon: LucideIcons.arrowDownToLine,
                  title: l10n.payAtDrop,
                  hint: l10n.payAtDropHint,
                  selected: _payAt == PayAt.drop,
                  onTap: () => setState(() => _payAt = PayAt.drop),
                ),
              ),
            ],
          ),
        ],
        // Strict Shakti: female riders only, OFF by default, opt-in per ride.
        if (flags['prila_shakti'] == true &&
            ref.watch(accountProfileProvider).valueOrNull?.isFemale == true)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(l10n.shaktiToggleTitle, style: text.titleSmall)),
                  Switch(
                    value: _shakti,
                    onChanged: (v) {
                      setState(() => _shakti = v);
                      _estimate();
                    },
                  ),
                ],
              ),
              if (ref.watch(shaktiNearbyCountProvider) == 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: PrilaSpace.xs),
                  child: Text(
                    l10n.shaktiNoneNearby,
                    style: text.bodySmall?.copyWith(color: context.prilaColors.textMuted),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Round white button floating over the map (the only place a soft shadow is allowed).
class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 44,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        shape: BoxShape.circle,
        boxShadow: c.floatingShadow,
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          icon: Icon(icon, size: 20, color: c.textPrimary),
          onPressed: onTap,
        ),
      ),
    );
  }
}

/// "Add stop" pill under the recenter button. Multi-stop is not built yet: it says so.
class _AddStopPill extends StatelessWidget {
  const _AddStopPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(999),
        boxShadow: c.floatingShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.diamondPlus, size: 18, color: c.textPrimary),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Elevated sticky footer: [Payment ›  |  % Offers ›] split row, then the pill Book button.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.applied,
    required this.upi,
    required this.onPayment,
    required this.onOffers,
    required this.cta,
  });
  final String? applied;
  final bool upi;
  final VoidCallback onPayment;
  final VoidCallback onOffers;
  final Widget cta;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final label = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600);
    final method = upi ? l10n.upiScanPay : l10n.cash;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: c.footerShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Two equal halves; each chevron sits right beside its own text.
              SizedBox(
                height: 46,
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: '${l10n.paymentMethodLabel}: $method',
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: onPayment,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Icon(
                                  upi
                                      ? LucideIcons.qrCode
                                      : LucideIcons.banknote,
                                  size: 20,
                                  color: c.textPrimary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    method,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: label,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  LucideIcons.chevronRight,
                                  size: 16,
                                  color: c.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 20,
                      child: VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: c.borderDefault,
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: applied ?? l10n.offers,
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: onOffers,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 16, right: 16),
                            child: Row(
                              children: [
                                Icon(
                                  applied == null
                                      ? LucideIcons.percent
                                      : LucideIcons.circleCheck,
                                  size: 18,
                                  color: applied == null
                                      ? c.textPrimary
                                      : c.pickupGreen,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    applied ?? l10n.offers,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: label?.copyWith(
                                      color: applied == null
                                          ? null
                                          : c.pickupGreen,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  LucideIcons.chevronRight,
                                  size: 18,
                                  color: c.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: cta,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vehicle row. Selected = outlined card with tagline + trip line; the rest are flat two-line rows.
/// Every row shows its own server fare.
class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.type,
    required this.name,
    required this.tagline,
    required this.badge,
    required this.capacity,
    required this.selected,
    required this.state,
    required this.onTap,
  });
  final String type;
  final String name;
  final String tagline;
  final String badge; // "" = none
  final int? capacity; // seats; null = hide
  final bool selected;
  final _QuoteState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final st = state;

    String? meta;
    String? fareText;
    int? discountPaise;
    var totalPaise = 0;
    if (st is _Ready) {
      final fare =
          (st.quote['fare'] as Map?)?.cast<String, dynamic>() ?? const {};
      totalPaise = (fare['totalPaise'] as num?)?.toInt() ?? 0;
      discountPaise = (fare['discountPaise'] as num?)?.toInt();
      fareText = inrExact(totalPaise);
      // One value drives both: the minutes shown and the drop time. (Showing "1 min" but adding 0
      // seconds is what made a very short trip say "Drop <now>".)
      final sec = (st.quote['durationSec'] as num?)?.toInt() ?? 0;
      final mins = max(1, (sec / 60).round());
      final dropAt = DateTime.now().add(Duration(minutes: mins));
      final drop = MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(dropAt))
          .toLowerCase(); // "10:39 pm"
      meta = l10n.tripMinDrop('$mins', drop);
    }

    final fareStyle = text.titleMedium?.copyWith(
      fontSize: selected ? 17 : 16,
      fontWeight: FontWeight.w700,
    );
    Widget trailing;
    if (st is _Loading) {
      trailing = const SkeletonBox(width: 48, height: 18);
    } else if (st is _Ready) {
      final original = (discountPaise ?? 0) > 0
          ? inrExact(totalPaise + discountPaise!)
          : null;
      trailing = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (original != null)
            Text(
              original,
              style: text.bodySmall?.copyWith(
                fontSize: 12,
                color: c.textMuted,
                decoration: TextDecoration.lineThrough,
              ),
            ),
          Text(fareText!, style: fareStyle),
        ],
      );
    } else {
      trailing = Text('—', style: fareStyle?.copyWith(color: c.textMuted));
    }

    final nameStyle = text.titleMedium?.copyWith(
      fontSize: 15.5,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
    );
    final tag = text.bodySmall?.copyWith(fontSize: 12.5, color: c.textMuted);
    final metaStyle = text.bodySmall?.copyWith(
      fontSize: 12,
      color: selected ? c.textSecondary : c.textMuted,
    );

    final seats = capacity;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
            ),
            if (!selected && badge.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: c.pickupGreenSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  badge.toUpperCase(),
                  style: text.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: c.pickupGreen,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (selected && tagline.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            tagline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tag,
          ),
        ],
        if (meta != null) ...[
          const SizedBox(height: 2),
          Row(
            children: [
              Flexible(
                child: Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: metaStyle,
                ),
              ),
              if (selected && seats != null) ...[
                Text(' · ', style: metaStyle),
                Icon(LucideIcons.user, size: 13, color: c.textSecondary),
                const SizedBox(width: 2),
                Text('$seats', style: metaStyle),
              ],
            ],
          ),
        ] else if (st is _Loading) ...[
          const SizedBox(height: 6),
          const SkeletonBox(width: 100, height: 11),
        ],
      ],
    );

    return Semantics(
      selected: selected,
      button: true,
      label: [name, ?fareText, ?meta].join(', '),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? c.brandDark : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: selected ? 11 : 9,
              ),
              child: Row(
                children: [
                  PrilaVehicleImage(type: type, width: 48, height: 34),
                  const SizedBox(width: 12),
                  Expanded(child: column),
                  const SizedBox(width: 12),
                  trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Radio-style row in the payment sheet.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.hint,
  });
  final IconData icon;
  final String title;
  final String? hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: c.bgPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          side: BorderSide(
            color: selected ? c.brandDark : c.borderDefault,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PrilaSpace.lg,
                vertical: PrilaSpace.md,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: c.textPrimary),
                  const SizedBox(width: PrilaSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleSmall),
                        if (hint != null) Text(hint!, style: text.bodySmall),
                      ],
                    ),
                  ),
                  Icon(
                    selected ? LucideIcons.circleDot : LucideIcons.circle,
                    size: 20,
                    color: selected ? c.brandDark : c.borderStrong,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Promo picker: type a code or tap one saved in Wallet. The server decides if it is valid.
class _OffersSheet extends ConsumerStatefulWidget {
  const _OffersSheet({
    required this.couponsEnabled,
    required this.applied,
    required this.onApply,
  });
  final bool couponsEnabled;
  final String applied;
  final void Function(String? code) onApply;

  @override
  ConsumerState<_OffersSheet> createState() => _OffersSheetState();
}

class _OffersSheetState extends ConsumerState<_OffersSheet> {
  late final _ctrl = TextEditingController(text: widget.applied);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final promos =
        ref.watch(walletSummaryProvider).valueOrNull?.promos ??
        const <PromoOffer>[];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.lg,
            0,
            PrilaSpace.lg,
            PrilaSpace.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.offersTitle, style: text.titleLarge),
              const SizedBox(height: PrilaSpace.md),
              if (widget.couponsEnabled) ...[
                TextField(
                  controller: _ctrl,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (v) =>
                      widget.onApply(v.trim().isEmpty ? null : v.trim()),
                  decoration: InputDecoration(
                    labelText: l10n.couponCode,
                    suffixIcon: TextButton(
                      onPressed: () => widget.onApply(
                        _ctrl.text.trim().isEmpty ? null : _ctrl.text.trim(),
                      ),
                      child: Text(l10n.apply),
                    ),
                  ),
                ),
                const SizedBox(height: PrilaSpace.md),
              ],
              if (promos.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: PrilaSpace.md),
                  child: Text(
                    l10n.noOffers,
                    style: text.bodyMedium?.copyWith(color: c.textMuted),
                  ),
                )
              else
                for (final p in promos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(LucideIcons.percent, color: c.textPrimary),
                    title: Text(p.code, style: text.titleSmall),
                    subtitle: Text(p.title),
                    onTap: () => widget.onApply(p.code),
                  ),
              if (widget.applied.isNotEmpty) ...[
                const SizedBox(height: PrilaSpace.sm),
                PrilaButton(
                  kind: PrilaButtonKind.secondary,
                  label: l10n.removeOffer,
                  onPressed: () => widget.onApply(null),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Big, two-line choice card (icon + title + one-line explanation). Radio semantics.
class _PayOption extends StatelessWidget {
  const _PayOption({
    required this.icon,
    required this.title,
    required this.hint,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: selected ? c.brandAccentSoft : c.bgPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          side: BorderSide(
            color: selected ? c.brandAccent : c.borderDefault,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: Padding(
              padding: const EdgeInsets.all(PrilaSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 20, color: c.textPrimary),
                      const Spacer(),
                      Icon(
                        selected ? LucideIcons.circleDot : LucideIcons.circle,
                        size: 20,
                        color: selected ? c.brandAccent : c.borderStrong,
                      ),
                    ],
                  ),
                  const SizedBox(height: PrilaSpace.sm),
                  Text(title, style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(hint, style: text.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slim one-line strip at the top of the sheet: why prices are above normal (night, rush hour, demand,
/// traffic) and by how much. Server sends the reasons with the quote; the price is locked once booked.
class _FareStrip extends StatelessWidget {
  const _FareStrip({required this.fare});

  final Map<String, dynamic> fare;

  @override
  Widget build(BuildContext context) {
    final reasons = fareReasonsFrom(fare);
    if (reasons.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final times = formatMultiplier(fare['priceMultiplier'] as num?);

    (IconData, String) info(FareReason r) => switch (r) {
      FareReason.night => (LucideIcons.moon, l10n.fareNight),
      FareReason.rushHour => (LucideIcons.clock, l10n.fareRushHour),
      FareReason.highDemand => (LucideIcons.trendingUp, l10n.fareHighDemand),
      FareReason.traffic => (LucideIcons.trafficCone, l10n.fareTraffic),
    };
    // "Night fare · 1.2×"
    final label = [
      for (final r in reasons) info(r).$2,
      ?(times == null ? null : '$times×'),
    ].join(' · ');

    return Semantics(
      container: true,
      label: [
        for (final r in reasons) info(r).$2,
        ?(times == null ? null : l10n.fareTimesNormal(times)),
      ].join(', '),
      child: ExcludeSemantics(
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: c.ratingAmber.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(info(reasons.first).$1, size: 14, color: c.ratingAmber),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(
                    fontSize: 12.5,
                    color: c.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
