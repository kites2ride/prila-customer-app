import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/motion/prila_tactile.dart';

import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/features/rides/domain/trip_format.dart';

import 'package:flutter/material.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/storage/secure_store.dart';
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
import 'package:customer/features/booking/presentation/coupon_sheet.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/application/trip_coupon.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/domain/coupon_messages.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/application/nearby_pilots_poller.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:customer/core/widgets/location_status_banner.dart';

/// quote_ready: route on the map + a server fare for EVERY service + one "Book" button.
/// Fares and route always come from the server (never computed in the app): one estimate per
/// service is requested in parallel, the backend caches the route so Google is not called per row.
class ConfirmRidePage extends ConsumerStatefulWidget {
  const ConfirmRidePage({
    super.key,
    this.fromRecent = false,
    this.initialEstimate,
  });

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

  /// Vehicle list scrolling: the selected row is scrolled into view (so its fare / discount is never hidden
  /// under the footer) and [_ScrollCue] hints when more rows sit below.
  final _listScroll = ScrollController();
  final _selectedRowKey = GlobalKey();
  String? _revealed;
  final _quotes = <String, _QuoteState>{}; // by service type
  var _booking = false;

  /// A Prila Shakthi row is the chosen option for the selected service (bike / auto).
  var _shakti = false;

  /// Server's `shakthiAvailability` (a woman rider in a Shakthi city): is any women pilot online per vehicle?
  Map<String, bool> _shakthiAvail = const {};
  static const _disclaimerKey = 'shakthi_disclaimer_seen';
  var _payAt = PayAt.parcelDefault;
  var _req = 0;

  // ── Coupons (admin-managed; every number comes from the server) ──
  /// The code the server accepted, and the trip facts ([_couponFor]) it was accepted for. It only counts as
  /// applied while those still match the quote on screen.
  CouponQuote? _coupon;
  String? _couponFor;

  /// A code saved in Wallet: validated once, as soon as a quote is ready.
  String? _pendingCode;

  /// Brief inline reason shown after a coupon was dropped on its own.
  String? _couponNote;
  Timer? _noteTimer;

  /// The coupon in effect was picked by the app (best saving), not by the rider.
  var _couponAuto = false;

  /// The rider removed the auto-applied coupon: leave it off for this quote (until the route / service / fare
  /// changes) or until they pick one.
  var _autoOff = false;
  String? _routeKey;

  /// Codes the server refused for the trip on screen / when booking: never auto-applied again here.
  final _autoSkip = <String>{};
  final _autoBad = <String>{};

  /// Offers for the trip on screen (`GET /coupons/available`).
  List<CouponOffer> _offers = const [];

  /// Trip facts the offers / coupon were last checked against ("type|payment|shakthi|farePaise").
  String? _couponCtx;
  var _couponReq = 0;
  var _offersReq = 0;
  String?
  _seedType; // service whose quote came from Search; skipped once by _estimate

  /// Idle vehicles of the selected service around the pickup (never other services').
  late final AnimatedVehicleMarkerController _vehicles =
      AnimatedVehicleMarkerController(vsync: this);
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

  void _readShakthiAvailability(Map<String, dynamic> quote) {
    final a = quote['shakthiAvailability'];
    if (a is Map) {
      _shakthiAvail = {
        for (final e in a.entries) e.key.toString(): e.value == true,
      };
    } else {
      // The server only sends this when Shakthi is on for the pickup city and the rider is allowed.
      _shakthiAvail = const {};
      _shakti = false;
    }
  }

  _QuoteState _stateOf(String type) => _quotes[type] ?? const _Loading();

  @override
  void initState() {
    super.initState();
    // A code saved in Wallet is validated once when the first quote is ready (never at estimate time).
    _pendingCode = ref.read(pendingCouponProvider);
    // Shakti is per ride and OFF unless the rider just tapped "Try Shakti Again".
    _shakti = ref.read(shaktiRequestProvider);
    ref.read(shaktiRequestProvider.notifier).state = false;
    final seed = widget.initialEstimate;
    if (seed != null) {
      _seedType = ref.read(bookingDraftProvider).serviceType;
      _quotes[_seedType!] = _Ready(seed);
      _readShakthiAvailability(seed);
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncCoupon());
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
    // Admin can flip Prila Shakthi for the city while this screen is open: re-read availability quietly
    // (no loading flicker, quotes untouched) so the switch appears / disappears without leaving the screen.
    _shakthiPoll = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _pollShakthiAvailability(),
    );
  }

  Timer? _shakthiPoll;
  var _shakthiPolling = false;

  Future<void> _pollShakthiAvailability() async {
    final d = ref.read(bookingDraftProvider);
    if (_shakthiPolling || _booking || !d.routeReady) return;
    if (d.serviceType != 'bike' && d.serviceType != 'auto') return;
    _shakthiPolling = true;
    try {
      final q = await ref
          .read(rideRepositoryProvider)
          .estimate(
            serviceType: d.serviceType,
            pickupLat: d.pickup!.lat,
            pickupLng: d.pickup!.lng,
            pickupName: d.pickup!.name,
            pickupAddress: d.pickup!.address,
            dropLat: d.drop!.lat,
            dropLng: d.drop!.lng,
            dropName: d.drop!.name,
            dropAddress: d.drop!.address,
            shakthi: false,
          );
      if (!mounted) return;
      final had = _shakthiAvail.isNotEmpty;
      setState(() => _readShakthiAvailability(q));
      if (had != _shakthiAvail.isNotEmpty) _fit();
    } catch (_) {
      // Quiet: the next tick retries.
    } finally {
      _shakthiPolling = false;
    }
  }

  /// Keeps the picker honest when ops hide / "Coming Soon" a service: the selection moves to one
  /// that is still bookable. Returns false (and leaves the screen) when none are left.
  bool _reconcileServices() {
    if (!mounted) return false;
    final d = ref.read(bookingDraftProvider);
    final rows = _services(d);
    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).servicesUnavailable),
        ),
      );
      if (context.canPop()) context.pop();
      return false;
    }
    if (!rows.any((s) => s.type == d.serviceType)) {
      final first = rows.first;
      ref
          .read(bookingDraftProvider.notifier)
          .setService(first.type, first.name);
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
    _shakthiPoll?.cancel();
    _nearby.stop();
    _vehicles.dispose();
    _noteTimer?.cancel();
    _listScroll.dispose();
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
      for (final s in applyServiceConfig(
        list,
        ref.read(serviceConfigProvider).services,
      ))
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
                // Only the selected service can be a Shakthi quote; the fare is identical either way.
                shakthi: _shakti && t == d.serviceType,
              );
          if (!mounted || req != _req) return; // a newer round is in flight
          _readShakthiAvailability(q);
          setState(() => _quotes[t] = _Ready(q));
          _syncCoupon();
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

  /// First Shakthi booking on this phone: one plain-language reminder, shown once.
  Future<bool> _confirmShakthiDisclaimer() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_disclaimerKey) == true) return true;
    if (!mounted) return false;
    final l10n = AppLocalizations.of(context);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.xl,
            0,
            PrilaSpace.xl,
            PrilaSpace.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.shakthiDisclaimerBody,
                style: Theme.of(ctx).textTheme.bodyLarge,
              ),
              const SizedBox(height: PrilaSpace.xl),
              PrilaButton(
                pill: true,
                minHeight: 50,
                label: l10n.shakthiDisclaimerConfirm,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.shakthiDisclaimerCancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) await prefs.setBool(_disclaimerKey, true);
    return ok == true;
  }

  /// Rider picked the regular or the Shakthi row of a service. The server needs a quote with the matching
  /// Shakthi flag, so the selected service is priced again when the choice changes (same fare either way).
  void _pick(ServiceTile svc, {required bool shakthi}) {
    final d = ref.read(bookingDraftProvider);
    final sameService = svc.type == d.serviceType;
    final changed = _shakti != shakthi;
    final otherServiceHadShakthi = !sameService && _shakti;
    setState(() => _shakti = shakthi);
    if (!sameService) {
      ref.read(bookingDraftProvider.notifier).setService(svc.type, svc.name);
      _syncNearby(serviceChanged: true);
      _fit(); // bike and cab may take different roads
    }
    final q = _stateOf(svc.type);
    final quoteIsShakthi = q is _Ready && q.quote['shakthiRequested'] == true;
    if (q is _Failed ||
        quoteIsShakthi != shakthi ||
        (changed && sameService) ||
        otherServiceHadShakthi) {
      _estimate(only: svc.type);
    }
    _syncCoupon();
  }

  // ───────────────────────── Coupons ─────────────────────────

  Map<String, dynamic> _fareOf(_QuoteState s) => s is _Ready
      ? ((s.quote['fare'] as Map?)?.cast<String, dynamic>() ?? const {})
      : const {};

  /// Facts of the selected service's quote, or null while it is loading / stale (Shakthi switch not yet priced).
  TripFacts? _couponTrip() {
    final d = ref.read(bookingDraftProvider);
    final s = _stateOf(d.serviceType);
    if (s is! _Ready) return null;
    final shakthi = s.quote['shakthiRequested'] == true;
    if (shakthi != _shakti) return null;
    final fare = (_fareOf(s)['totalPaise'] as num?)?.toInt() ?? 0;
    return TripFacts(type: d.serviceType, farePaise: fare, shakthi: shakthi);
  }

  /// The coupon in effect: only while the quote on screen is the one it was validated for.
  CouponQuote? get _activeCoupon {
    final c = _coupon;
    if (c == null) return null;
    return _couponTrip()?.key == _couponFor ? c : null;
  }

  void _note(String code, Object error) {
    final l10n = AppLocalizations.of(context);
    _noteTimer?.cancel();
    _couponNote = l10n.couponClearedNote(code, couponErrorMessage(l10n, error));
    _noteTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _couponNote = null);
    });
  }

  /// Re-checks the coupon (and refreshes the offers) whenever the service, Shakthi choice, payment method or
  /// the quote's fare changed. A coupon the server no longer accepts is cleared with a short reason.
  void _syncCoupon() {
    if (!mounted) return;
    if (!ref.read(couponsEnabledProvider)) {
      if (_coupon != null ||
          _pendingCode != null ||
          _offers.isNotEmpty ||
          _couponNote != null) {
        setState(() {
          _coupon = null;
          _couponFor = null;
          _pendingCode = null;
          _couponNote = null;
          _couponAuto = false;
          _offers = const [];
          _couponCtx = null;
        });
      }
      return;
    }
    final trip = _couponTrip();
    if (trip == null || trip.key == _couponCtx) return;
    _couponCtx = trip.key;
    final dr = ref.read(bookingDraftProvider);
    final rk =
        '${dr.pickup?.lat},${dr.pickup?.lng}>${dr.drop?.lat},${dr.drop?.lng}';
    if (rk != _routeKey) {
      _routeKey = rk;
      _autoBad.clear(); // new route: codes the server refused at booking get another chance
    }
    // New quote (route, service, Shakthi or fare changed): a removed auto coupon is evaluated again.
    _autoOff = false;
    _autoSkip.clear();
    final fare = _fareOf(_stateOf(trip.type));
    if (couponStackingBlocked(fare)) {
      _couponReq++;
      _offersReq++;
      setState(() {
        _coupon = null;
        _couponFor = null;
        _couponAuto = false;
        _pendingCode = null;
        _offers = const [];
      });
      return;
    }
    _loadOffers(trip);
    final code = _coupon?.code ?? _pendingCode;
    if (code != null) _revalidate(code, trip);
  }

  Future<void> _loadOffers(TripFacts trip) async {
    final req = ++_offersReq;
    List<CouponOffer> list;
    try {
      list = await ref
          .read(couponRepositoryProvider)
          .available(
            citySlug: ref.read(bootstrapProvider).valueOrNull?.citySlug,
            serviceType: trip.type,
            paymentMethod: kBookingPaymentMethod,
            farePaise: trip.farePaise,
            shakthiRequested: trip.shakthi,
          );
    } catch (_) {
      list = const [];
    }
    if (!mounted || req != _offersReq) return;
    setState(() => _offers = list);
    _maybeAutoApply(trip);
  }

  /// Nothing picked by the rider: apply the offer the server says saves the most for this fare. The saving
  /// shown is the one `POST /coupons/validate` returns; the app never works out a discount itself.
  Future<void> _maybeAutoApply(TripFacts trip) async {
    if (!mounted || !ref.read(couponsEnabledProvider)) return;
    if (_autoOff ||
        _coupon != null ||
        _pendingCode != null ||
        trip.key != _couponCtx)
      return;
    final best = bestAutoOffer(_offers, skip: {..._autoSkip, ..._autoBad});
    if (best == null) return;
    final req = ++_couponReq;
    final result = await checkCoupon(
      ref.read(couponRepositoryProvider),
      best.code,
      trip,
      citySlug: ref.read(bootstrapProvider).valueOrNull?.citySlug,
    );
    if (!mounted || req != _couponReq || trip.key != _couponCtx) return;
    if (_autoOff || _coupon != null || _pendingCode != null) return;
    switch (result) {
      case CouponKept(:final quote):
        setState(() {
          _coupon = quote;
          _couponFor = trip.key;
          _couponAuto = true;
        });
      case CouponUnchecked():
        _couponCtx = null; // retry on the next change
      case CouponCleared():
        _autoSkip.add(best.code);
        _maybeAutoApply(trip); // next best, if any
    }
  }

  Future<void> _revalidate(String code, TripFacts trip) async {
    final req = ++_couponReq;
    final result = await checkCoupon(
      ref.read(couponRepositoryProvider),
      code,
      trip,
      citySlug: ref.read(bootstrapProvider).valueOrNull?.citySlug,
    );
    if (!mounted || req != _couponReq || trip.key != _couponCtx) return;
    // Was the code being re-checked the one the app applied itself?
    final wasAuto = _couponAuto && _coupon?.code == code;
    switch (result) {
      case CouponKept(:final quote):
        setState(() {
          _coupon = quote;
          _couponFor = trip.key;
          _couponAuto = wasAuto;
          _pendingCode = null;
          if (!wasAuto) _couponNote = null;
        });
      case CouponUnchecked():
        _couponCtx = null; // try again on the next change; meanwhile the full fare is shown
      case CouponCleared(:final failure):
        _autoSkip.add(code);
        setState(() {
          _coupon = null;
          _couponFor = null;
          _couponAuto = false;
          _pendingCode = null;
          // The rider's own pick gets a short reason; a code the app chose itself is replaced silently.
          if (!wasAuto) _note(code, failure);
        });
        _maybeAutoApply(trip); // fall back to the best eligible coupon
    }
  }

  /// Sheet "Apply": returns null when accepted, else the failure to show.
  Future<Object?> _tryApply(String code) async {
    final trip = _couponTrip();
    if (trip == null) return const UnknownFailure();
    final result = await checkCoupon(
      ref.read(couponRepositoryProvider),
      code,
      trip,
      citySlug: ref.read(bootstrapProvider).valueOrNull?.citySlug,
    );
    if (!mounted) return null;
    switch (result) {
      case CouponKept(:final quote):
        _couponReq++;
        setState(() {
          _coupon = quote;
          _couponFor = trip.key;
          _couponCtx = trip.key;
          _couponAuto = false;
          _autoOff = false;
          _pendingCode = null;
          _couponNote = null;
        });
        HapticFeedback.selectionClick();
        return null;
      case CouponCleared(:final failure):
        return failure;
      case CouponUnchecked():
        return const NetworkFailure();
    }
  }

  void _removeCoupon() {
    _couponReq++;
    setState(() {
      _coupon = null;
      _couponFor = null;
      _couponAuto = false;
      _autoOff = true; // respect the removal: no re-apply until the route changes or the rider picks one
      _pendingCode = null;
      _couponNote = null;
    });
    ref.read(pendingCouponProvider.notifier).state = null;
  }

  Future<void> _book() async {
    final type = ref.read(bookingDraftProvider).serviceType;
    final s = _stateOf(type);
    if (s is! _Ready || _booking) return;
    final quoteId = s.quote['quoteId'] as String?;
    if (quoteId == null) return;
    // The quote on screen must be the Shakthi one when a Shakthi row is chosen (and only then).
    if ((s.quote['shakthiRequested'] == true) != _shakti) return;
    if (_shakti && !await _confirmShakthiDisclaimer()) return;
    if (!mounted) return;
    setState(() => _booking = true);
    try {
      final ride = await ref
          .read(rideRepositoryProvider)
          .bookResilient(
            // The idempotency key is persisted per quote (also across restarts), and a timeout checks
            // GET /rides/active before failing: retries can never create two rides.
            quoteId: quoteId,
            payAt: type == 'parcel' ? _payAt.json : null,
            couponCode: _activeCoupon?.code,
          );
      final id = ride['id'] as String?;
      ref.read(pendingCouponProvider.notifier).state = null;
      HapticFeedback.mediumImpact(); // booked
      await ref.read(rideSessionProvider.notifier).refreshActive();
      ref.invalidate(myPlacesProvider);
      if (id != null && mounted) context.go('/ride/$id');
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (e is AppFailure && e.code == 'PROFILE_INCOMPLETE') {
        // The server says Basic Details are unfinished: back to the form, no booking.
        await ref
            .read(secureStoreProvider)
            .write(SecureStore.profileCompletedKey, '0');
        if (mounted) context.go('/profile-setup');
        return;
      }
      if (e is AppFailure &&
          (e.code == 'SERVICE_UNAVAILABLE' ||
              e.code == 'SERVICE_COMING_SOON')) {
        // Ops turned this service off after the quote: say so, then drop it from the picker.
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
        await ref.read(serviceConfigProvider.notifier).refresh();
        _reconcileServices();
      } else if (e is AppFailure && e.code == OutOfServiceState.code) {
        setState(() => _quotes[type] = _OutOfArea(e.message));
      } else if (e is AppFailure &&
          (e.code == 'COUPONS_DISABLED' ||
              (e.code?.startsWith('COUPON_') ?? false))) {
        // The server refused the coupon at booking (limit taken, paused, ...). Nothing was booked:
        // drop it, say why, and let the rider book at the shown full fare.
        final code = _coupon?.code ?? '';
        _couponReq++;
        if (code.isNotEmpty) _autoBad.add(code);
        setState(() {
          _coupon = null;
          _couponFor = null;
          _couponAuto = false;
          _pendingCode = null;
          _note(code, e);
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(couponErrorMessage(l10n, e))));
        _couponCtx = null;
        _syncCoupon();
      } else if (e is AppFailure && e.code == 'PAYMENT_METHOD_UNAVAILABLE') {
        // e.g. UPI switched off: nothing was booked, tell the rider to pick cash.
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.paymentMethodUnavailable)));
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
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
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
    if (_couponTrip() == null) return;
    setState(() => _couponNote = null);
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => CouponSheet(
        offers: _offers,
        appliedCode: _activeCoupon?.code,
        appliedSaving: _activeCoupon == null
            ? null
            : inrExact(_activeCoupon!.discountPaise),
        appliedAuto: _couponAuto,
        onApply: _tryApply,
        onRemove: _removeCoupon,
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
    // Coupons switched off (or on) while this screen is open: the coupon UI follows at once.
    final couponsOn = ref.watch(couponsEnabledProvider);
    ref.listen(couponsEnabledProvider, (_, _) => _syncCoupon());
    final rows = _services(d);
    // One Prila Shakthi switch for women riders on Bike / Auto. The server decides per pickup city (admin
    // switch, rider blocked) by sending `shakthiAvailability` with every estimate, so the admin ON/OFF is live here.
    final shakthiOffered =
        _shakthiAvail.isNotEmpty &&
        ref.watch(accountProfileProvider).valueOrNull?.isFemale == true &&
        (d.serviceType == 'bike' || d.serviceType == 'auto');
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

    final pinMarkers = <Marker>{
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
    // Late-cancel fees the server adds to this ride on top of the fare: always told before Book.
    final cancelDues = sel is _Ready
        ? ((sel.quote['cancelDuesPaise'] as num?)?.toInt() ?? 0)
        : 0;
    final flags = cfg?.flags ?? const <String, bool>{};
    final footer = _footerCta(l10n, d, sel);
    final activeCoupon = couponsOn ? _activeCoupon : null;
    final couponBlocked = couponStackingBlocked(fareMap);
    // The applied coupon lives only in the footer's coupon cell (and its sheet); here just the short
    // "your coupon was removed because..." note can appear under the list.
    final couponLine = couponsOn && sel is _Ready && _couponNote != null;

    // Sheet = handle + (slim fare strip) + vehicle list, then the footer. It hugs its content but is
    // capped at 56% of the screen, so the map always keeps at least 44%.
    // Rows and the footer grow with the system font scale, so the height estimates do too (the list is still
    // capped at 56% of the screen below).
    final fontScale = max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14);
    final footerH = footer == null
        ? safe.bottom
        : _footerH + 24 * (fontScale - 1) + safe.bottom;
    final blocked =
        sel is _OutOfArea; // nothing bookable: hide the vehicle list
    final wanted = blocked
        ? 280.0
        : 22 +
              (hasFareNote ? 34 : 0) +
              (cancelDues > 0 ? 34 * fontScale : 0) +
              (80 + (rows.length - 1) * 58) * fontScale +
              (shakthiOffered ? 72 : 0) +
              (couponLine ? 56 : 0) +
              12 +
              8;
    final listH = wanted
        .clamp(120.0, max(120.0, screen.height * 0.56 - footerH))
        .toDouble();
    final sheetTop =
        listH + footerH; // distance from the screen bottom to the sheet top
    final fastest = _fastestType(rows);
    // Sheet height changes (fare strip, Shakthi switch, coupon note) glide instead of jumping.
    final reduced = PrilaMotion.reduced(context);
    final sheetDur = reduced ? Duration.zero : PrilaMotion.normal;

    // Bring the chosen row (and its fare) into view when the choice or its quote state changes.
    final revealKey = '${d.serviceType}|${sel.runtimeType}';
    if (_revealed != revealKey) {
      _revealed = revealKey;
      void reveal() {
        final ctx = _selectedRowKey.currentContext;
        if (!mounted || ctx == null) return;
        Scrollable.ensureVisible(
          ctx,
          duration: PrilaMotion.fast,
          curve: PrilaMotion.curve,
        );
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        reveal();
        // The list viewport may still be resizing with the sheet: settle once more after it lands.
        if (sheetDur > Duration.zero) {
          Future<void>.delayed(sheetDur, () {
            if (mounted && _revealed == revealKey) reveal();
          });
        }
      });
    }

    return Scaffold(
      // Keyboard (from a sheet above) must not resize the map platform view every frame.
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            // Full-bleed: the sheet height goes into the map padding instead of resizing the platform view.
            child: ListenableBuilder(
              listenable: _vehicles.revision,
              builder: (context, _) => PrilaMap(
                // Recent-place tap has no pickup yet: open on the drop, not the default city centre.
                initialTarget:
                    d.pickup?.latLng ?? d.drop?.latLng ?? kLaunchCityCenter,
                initialZoom: 14,
                markers: {
                  ..._vehicles.markers(
                    iconFor: (t) => VehicleMarkerFactory.cached(t, dpr),
                    zIndex: 0,
                  ),
                  ...pinMarkers,
                },
                polylines: polylines,
                // Top: room for the pills. Bottom: the sheet's height + the docked floating buttons, so the
                // route and pins centre in the visible area above the sheet (newLatLngBounds honours it).
                padding: EdgeInsets.fromLTRB(
                  48,
                  safe.top + 72,
                  48,
                  sheetTop + 74,
                ),
                onMapCreated: (c) {
                  _map = c;
                  _fit();
                },
              ),
            ),
          ),
          // Non-blocking GPS / permission strip; booking stays usable without it.
          Positioned(
            left: 16,
            right: 16,
            top: safe.top + 72,
            child: const LocationStatusBanner(),
          ),
          // Floating controls, docked 12 above the sheet (they ride along with its height animation).
          AnimatedPositioned(
            duration: sheetDur,
            curve: PrilaMotion.curve,
            left: 16,
            bottom: sheetTop + 12,
            child: _MapButton(
              icon: LucideIcons.arrowLeft,
              size: 40,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onTap: () => context.pop(),
            ),
          ),
          AnimatedPositioned(
            duration: sheetDur,
            curve: PrilaMotion.curve,
            right: 16,
            bottom: sheetTop + 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // "Add stop" stays hidden until multi-stop rides exist.
                _MapButton(
                  icon: LucideIcons.locateFixed,
                  size: 40,
                  tooltip: l10n.recenter,
                  onTap: _fit,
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
                    AnimatedContainer(
                      duration: sheetDur,
                      curve: PrilaMotion.curve,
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
                          if (cancelDues > 0)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                              child: _CancelDuesStrip(paise: cancelDues),
                            ),
                          Expanded(
                            child: _ScrollCue(
                              controller: _listScroll,
                              child: SingleChildScrollView(
                              controller: _listScroll,
                              // Top inset so the selected (first) vehicle card is never clipped by the handle area.
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (shakthiOffered && !blocked)
                                    _ShakthiSwitch(
                                      on: _shakti,
                                      note:
                                          _shakthiAvail[d.serviceType] == false
                                          ? l10n.shakthiUnavailable
                                          : null,
                                      onChanged: (v) => _pick(
                                        rows.firstWhere(
                                          (r) => r.type == d.serviceType,
                                        ),
                                        shakthi: v,
                                      ),
                                    ),
                                  for (final (i, svc)
                                      in (blocked
                                              ? const <ServiceTile>[]
                                              : rows)
                                          .indexed) ...[
                                    KeyedSubtree(
                                      key: svc.type == d.serviceType
                                          ? _selectedRowKey
                                          : null,
                                      child: _ServiceRow(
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
                                      coupon: svc.type == d.serviceType
                                          ? activeCoupon
                                          : null,
                                      onTap: svc.type == d.serviceType
                                          ? null
                                          : () => _pick(
                                              svc,
                                              shakthi:
                                                  _shakti &&
                                                  (svc.type == 'bike' ||
                                                      svc.type == 'auto'),
                                            ),
                                    ).prilaEnter(context, index: i),
                                    ),
                                  ],
                                  // Details fade/size in when the quote lands instead of popping in.
                                  _SizeIn(
                                    reduced: reduced,
                                    child: _CrossFade(
                                      reduced: reduced,
                                      alignment: AlignmentDirectional.topStart,
                                      child: KeyedSubtree(
                                        key: ValueKey(
                                          '${d.serviceType}|${sel.runtimeType}',
                                        ),
                                        child: _details(
                                          context,
                                          l10n,
                                          d,
                                          sel,
                                          flags,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (couponLine)
                                    CouponNote(note: _couponNote!),
                                  const SizedBox(height: PrilaSpace.lg),
                                ],
                              ),
                            ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (footer != null)
                      _Footer(
                        offers: !couponsOn
                            ? null
                            : _OffersEntry(
                                label: _offersLabel(l10n, activeCoupon),
                                applied: activeCoupon != null,
                                onTap: couponBlocked || sel is! _Ready
                                    ? null
                                    : _openOffers,
                              ),
                        upi: ref.watch(paymentPrefProvider) == PaymentPref.upi,
                        onPayment: _openPayment,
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

  /// Text of the footer's coupon cell: "₹30 off" once a coupon is in the fare, otherwise just "Coupons".
  /// (The code, "Auto-applied" and Remove live in the coupon sheet, never in this half-width cell.)
  String _offersLabel(AppLocalizations l10n, CouponQuote? applied) =>
      applied != null
      ? l10n.couponOff(inrExact(applied.discountPaise))
      : l10n.coupons;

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

/// What the footer's coupon half shows (`null` entry = coupons off, nothing shown).
class _OffersEntry {
  const _OffersEntry({
    required this.label,
    required this.applied,
    required this.onTap,
  });
  final String label;
  final bool applied;

  /// null = shown but disabled (a discount is already in the fare, or no quote yet).
  final VoidCallback? onTap;
}

/// Public only so tests can render it. A short reason under the vehicle list when the rider's own coupon was
/// dropped (e.g. "BIKE30 was removed: not valid for this trip."). The applied coupon itself is NOT shown here:
/// it appears once, in the footer's coupon cell, and is managed in the coupon sheet.
class CouponNote extends StatelessWidget {
  const CouponNote({super.key, required this.note});
  final String note;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: PrilaSpace.sm),
      child: Row(
        key: const ValueKey('coupon-note'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(LucideIcons.info, size: 16, color: c.textMuted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              note,
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// "+ ₹20 cancellation fee from an earlier ride", above the vehicle list.
class _CancelDuesStrip extends StatelessWidget {
  const _CancelDuesStrip({required this.paise});
  final int paise;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Row(
      key: const ValueKey('cancel-dues'),
      children: [
        Icon(LucideIcons.info, size: 16, color: c.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            AppLocalizations.of(context).cancelDuesAdded(inrExact(paise)),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 12.5,
              color: c.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Elevated sticky footer: [Payment ›  |  % Offers ›] split row, then the pill Book button.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.offers,
    required this.upi,
    required this.onPayment,
    required this.cta,
  });

  /// null = coupons are off: the entry is not shown at all.
  final _OffersEntry? offers;
  final bool upi;
  final VoidCallback onPayment;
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
                height: 48,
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
                    if (offers != null) ...[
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
                          enabled: offers!.onTap != null,
                          label: offers!.label,
                          excludeSemantics: true,
                          child: PrilaPressable(
                            key: const ValueKey('footer-coupon'),
                            onTap: offers!.onTap,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 16,
                                right: 16,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    offers!.applied
                                        ? LucideIcons.badgeCheck
                                        : LucideIcons.tag,
                                    size: 18,
                                    color: offers!.onTap == null
                                        ? c.textMuted
                                        : (offers!.applied
                                              ? c.pickupGreen
                                              : c.textPrimary),
                                  ),
                                  const SizedBox(width: 8),
                                  // Expanded: the label takes all the room before the chevron (no dead gap, no cut-off code).
                                  Expanded(
                                    child: Text(
                                      offers!.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: label?.copyWith(
                                        fontWeight: offers!.applied
                                            ? FontWeight.w700
                                            : null,
                                        color: offers!.onTap == null
                                            ? c.textMuted
                                            : (offers!.applied
                                                  ? c.pickupGreen
                                                  : null),
                                      ),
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
                    ],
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
/// Small chevron pill docked at the bottom of a scrollable list while more content sits below it. Flat (1px
/// border, no gradient or shadow); tapping scrolls down one page. Hidden once the end is reached.
class _ScrollCue extends StatefulWidget {
  const _ScrollCue({required this.controller, required this.child});
  final ScrollController controller;
  final Widget child;

  @override
  State<_ScrollCue> createState() => _ScrollCueState();
}

class _ScrollCueState extends State<_ScrollCue> {
  var _more = false;

  bool _sync(ScrollMetrics m) {
    final more = m.extentAfter > 12;
    if (more != _more) {
      // Metrics notifications can fire during layout: apply on the next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && more != _more) setState(() => _more = more);
      });
    }
    return false;
  }

  void _scrollDown() {
    final p = widget.controller.position;
    widget.controller.animateTo(
      min(p.pixels + p.viewportDimension * 0.8, p.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _sync(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _sync(n.metrics),
        child: Stack(
          children: [
            widget.child,
            if (_more)
              Positioned(
                left: 0,
                right: 0,
                bottom: 4,
                child: Center(
                  // The list itself is scrollable for screen readers; the cue is only a visual hint.
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _scrollDown,
                      child: Container(
                        width: 48,
                        height: 30,
                        decoration: BoxDecoration(
                          color: c.bgPrimary,
                          borderRadius: BorderRadius.circular(PrilaRadius.pill),
                          border: Border.all(color: c.borderDefault),
                        ),
                        child: Icon(
                          LucideIcons.chevronDown,
                          size: 18,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
    this.coupon,
  });

  /// Server-accepted coupon for this row (selected service only): shows the struck-through original fare
  /// and the server's final fare.
  final CouponQuote? coupon;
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
      if (coupon != null) totalPaise = coupon!.finalFarePaise;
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
    // Motion: reduce-motion (and widget tests) get instant changes.
    final reduced = PrilaMotion.reduced(context);
    final fast = reduced ? Duration.zero : PrilaMotion.fast;
    Widget trailing;
    if (st is _Loading) {
      trailing = const SkeletonBox(
        key: ValueKey('fare-skeleton'),
        width: 48,
        height: 18,
      );
    } else if (st is _Ready) {
      final original = coupon != null
          ? inrExact(coupon!.originalFarePaise)
          : ((discountPaise ?? 0) > 0
                ? inrExact(totalPaise + discountPaise!)
                : null);
      trailing = Column(
        key: const ValueKey('fare-ready'),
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
          // Rolls to the new fare when the service or a coupon changes (tabular digits, no jitter).
          PrilaAnimatedAmount(
            paise: totalPaise,
            format: inrExact,
            style: fareStyle,
          ),
        ],
      );
    } else {
      trailing = Text(
        '—',
        key: const ValueKey('fare-none'),
        style: fareStyle?.copyWith(color: c.textMuted),
      );
    }
    // Skeleton -> real fare cross-fades instead of hard-cutting (keys switch only on state change,
    // so a new fare still rolls inside PrilaAnimatedAmount).
    trailing = _CrossFade(
      reduced: reduced,
      alignment: Alignment.centerRight,
      child: trailing,
    );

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
        // The tagline only shows on the selected row; grow/shrink it so row heights animate.
        _SizeIn(
          reduced: reduced,
          child: selected && tagline.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tag,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        // Meta skeleton -> real "x min · drop" cross-fades (and the height change animates).
        _SizeIn(
          reduced: reduced,
          child: _CrossFade(
            reduced: reduced,
            alignment: AlignmentDirectional.topStart,
            child: meta != null
                ? Padding(
                    key: const ValueKey('meta-ready'),
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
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
                          Icon(
                            LucideIcons.user,
                            size: 13,
                            color: c.textSecondary,
                          ),
                          const SizedBox(width: 2),
                          Text('$seats', style: metaStyle),
                        ],
                      ],
                    ),
                  )
                : st is _Loading
                ? const Padding(
                    key: ValueKey('meta-skeleton'),
                    padding: EdgeInsets.only(top: 6),
                    child: SkeletonBox(width: 100, height: 11),
                  )
                : const SizedBox(
                    key: ValueKey('meta-none'),
                    width: double.infinity,
                  ),
          ),
        ),
      ],
    );

    return Semantics(
      selected: selected,
      button: true,
      enabled: true,
      label: [name, ?fareText, ?meta].join(', '),
      excludeSemantics: true,
      child: Opacity(
        opacity: 1,
        // The selection ring fades between rows instead of snapping.
        child: AnimatedContainer(
          duration: fast,
          curve: PrilaMotion.curve,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              // Same hue at zero alpha, so the fade never passes through black.
              color: selected ? c.brandDark : c.brandDark.withValues(alpha: 0),
              width: 1.2,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            child: PrilaPressable(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: AnimatedPadding(
                duration: fast,
                curve: PrilaMotion.curve,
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
      ),
    );
  }
}

/// Animates its child's height changes (PrilaMotion.normal, easeOutCubic). Width is kept full so only
/// the height moves. Reduce-motion (and widget tests): the child is returned as is.
class _SizeIn extends StatelessWidget {
  const _SizeIn({required this.reduced, required this.child});
  final bool reduced;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduced) return child;
    return AnimatedSize(
      duration: PrilaMotion.normal,
      curve: PrilaMotion.curve,
      alignment: AlignmentDirectional.topStart,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

/// Cross-fades between children with different keys (PrilaMotion.fast). Same key = in-place update, no
/// fade. Reduce-motion (and widget tests): the child is returned as is.
class _CrossFade extends StatelessWidget {
  const _CrossFade({
    required this.reduced,
    required this.alignment,
    required this.child,
  });
  final bool reduced;
  final AlignmentGeometry alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduced) return child;
    return AnimatedSwitcher(
      duration: PrilaMotion.fast,
      switchInCurve: PrilaMotion.curve,
      switchOutCurve: PrilaMotion.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        children: [...previous, ?current],
      ),
      child: child,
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

/// Women riders: one switch. ON = only women pilots are offered the ride; OFF = any nearby pilot.
class _ShakthiSwitch extends StatelessWidget {
  const _ShakthiSwitch({required this.on, required this.onChanged, this.note});
  final bool on;
  final String? note;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: on ? c.textPrimary : c.borderDefault),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.shakthiSwitchTitle,
                  style: text.titleSmall?.copyWith(color: c.textPrimary),
                ),
                Text(
                  on ? (note ?? l10n.shakthiTagline) : l10n.shakthiSwitchOff,
                  style: text.bodySmall?.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          Switch(value: on, onChanged: onChanged),
        ],
      ),
    );
  }
}
