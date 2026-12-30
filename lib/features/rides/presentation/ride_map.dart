import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/maps/animated_vehicle_markers.dart';
import 'package:customer/core/maps/geo.dart';
import 'package:customer/core/maps/map_markers.dart';
import 'package:customer/core/maps/vehicle_marker_factory.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_map.dart';
import 'package:customer/features/rides/application/nearby_pilots_poller.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Live ride map. Uses only data already in the ride (route from the estimate,
/// pilot position from our servers) — zero Google API calls while riding.
class RideMap extends ConsumerStatefulWidget {
  const RideMap({
    super.key,
    required this.ride,
    this.topInset = 0,
    this.bottomInset = 0,
  });
  final Map<String, dynamic> ride;

  /// Space covered by UI floating over the map (top buttons / bottom sheet), so the route and
  /// pins are framed in the visible part and the Google logo stays readable.
  final double topInset;
  final double bottomInset;

  @override
  ConsumerState<RideMap> createState() => _RideMapState();
}

LatLng? _point(Object? geo) {
  final c = (geo as Map?)?['coordinates'];
  if (c is List && c.length == 2 && c[0] is num && c[1] is num) {
    return LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble());
  }
  return null;
}

class _RideMapState extends ConsumerState<RideMap>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _pilotId = 'assigned';

  GoogleMapController? _map;

  /// Glides the assigned pilot's marker over one poll interval (2 s): from where it is drawn now to
  /// the newly polled fix (position and heading), so it moves continuously instead of jumping.
  late final AnimatedVehicleMarkerController _pilot =
      AnimatedVehicleMarkerController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
        onSettled: () {
          if (mounted && _fittedFor == null) _fit();
        },
      );

  /// Idle vehicles of the booked service, shown only while still searching.
  late final AnimatedVehicleMarkerController _idle =
      AnimatedVehicleMarkerController(vsync: this);
  late final NearbyPilotsPoller _nearby = NearbyPilotsPoller(
    fetch: (lat, lng, type) => ref
        .read(nearbyPilotsRepositoryProvider)
        .nearby(lat: lat, lng: lng, serviceType: type),
    onResult: (pilots) {
      if (mounted && _searching(_status)) _idle.update(pilots);
    },
  );

  var _programmaticMove = false;
  var _userMoved = false;
  String? _fittedFor;

  /// Bottom inset the camera was last framed for. The page animates the inset with the sheet
  /// (small steps every frame), so "moved more than 40 px" is measured from the last framing, and the
  /// re-frame waits until the inset has settled — one smooth camera move, not one per frame.
  double _fitInset = 0;
  Timer? _insetSettle;

  /// Radar ring around the pickup pin while we look for a pilot. A flat map circle that grows and fades
  /// (no gradient). Quantised to 20 steps a cycle so the map only gets ~8 small updates a second.
  static const _pulseSteps = 20;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..addListener(_onPulse);

  /// Drives only the map layer (ListenableBuilder in [build]), never the whole screen.
  final _pulseStep = ValueNotifier<int>(0);

  void _onPulse() {
    final step = (_pulse.value * _pulseSteps).floor();
    if (step != _pulseStep.value) _pulseStep.value = step;
  }

  /// Start / stop the ring with the searching state. Reduced motion: one static ring, no loop.
  void _syncPulse() {
    final on = _searching(_status) && _pickup != null;
    if (on && !_pulse.isAnimating && !PrilaMotion.reduced(context)) {
      _pulse.repeat();
    } else if (!on && (_pulse.isAnimating || _pulseStep.value != 0)) {
      _pulse.stop();
      _pulseStep.value = 0;
    }
  }

  Set<Circle> _pulseCircles(Color color) {
    final p = _pickup;
    if (p == null || !_searching(_status)) return const {};
    final t = PrilaMotion.reduced(context)
        ? 0.5
        : Curves.easeOut.transform(_pulseStep.value / _pulseSteps);
    return {
      Circle(
        circleId: const CircleId('pickup_pulse'),
        center: p,
        radius: 25 + 175 * t, // metres: 25 → 200
        fillColor: color.withValues(alpha: 0.16 * (1 - t)),
        strokeColor: color.withValues(alpha: 0.55 * (1 - t)),
        strokeWidth: 2,
        zIndex: 0,
      ),
    };
  }

  Map<String, dynamic> get _ride => widget.ride;
  String? get _status => _ride['status'] as String?;
  static bool _searching(String? s) => s == 'searching' || s == 'requested';
  LatLng? get _pickup => _point((_ride['pickup'] as Map?)?['location']);
  LatLng? get _drop => _point((_ride['drop'] as Map?)?['location']);
  LatLng? get _shown => _pilot.positionOf(_pilotId);

  List<LatLng> get _route {
    final enc = _ride['routePolyline'] as String?;
    final pts = enc != null && enc.isNotEmpty
        ? Geo.decodePolyline(enc)
        : const <LatLng>[];
    if (pts.length >= 2) return pts;
    return [?_pickup, ?_drop];
  }

  /// The assigned pilot's own vehicle; falls back to the booked service.
  String get _vehicleType => normalizeVehicleType(
    (_ride['pilot'] as Map?)?['vehicleType'] ?? _ride['serviceType'],
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _syncVehicles(initial: true);
  }

  /// Back from the background the glide timeline is meaningless: snap to the newest coordinate now.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncVehicles(); // newest fix already in the ride (stale ones are ignored)
      _pilot.snap();
    }
  }

  var _iconsReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Draw the vehicle icons once (cached app-wide); repaint when they are ready.
    _syncPulse();
    VehicleMarkerFactory.preload(MediaQuery.devicePixelRatioOf(context))
        .then((_) {
          if (mounted && !_iconsReady) setState(() => _iconsReady = true);
        }, onError: (_) {});
  }

  @override
  void didUpdateWidget(covariant RideMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncVehicles();
    _syncPulse();
    if (_status != oldWidget.ride['status'] ||
        (widget.bottomInset - oldWidget.bottomInset).abs() > 40 ||
        widget.topInset != oldWidget.topInset) {
      _fit(force: true);
    } else if (widget.bottomInset != oldWidget.bottomInset) {
      // Inset is gliding with the sheet: re-frame once it stops, if it drifted from the last framing.
      _insetSettle?.cancel();
      _insetSettle = Timer(PrilaMotion.fast, () {
        if (mounted && (widget.bottomInset - _fitInset).abs() > 40) {
          _fit(force: true);
        }
      });
    }
  }

  /// Searching → nearby idle vehicles. Pilot assigned → only that pilot's moving marker.
  void _syncVehicles({bool initial = false}) {
    final next = _point(_ride['lastPilotLocation']);
    final assigned = _ride['pilotId'] != null && !_searching(_status);
    if (!assigned) {
      // Pilot cancelled → searching again: drop the old pilot marker at once.
      _pilot.clear();
      final pickup = _pickup;
      final type = _ride['serviceType'];
      if (_searching(_status) && pickup != null && type is String) {
        _nearby.start(pickup, type);
      } else {
        _nearby.stop();
        _idle.clear();
      }
      return;
    }
    _nearby.stop();
    _idle.clear(); // a pilot is assigned: no idle vehicles any more
    if (next != null) {
      // Never write coordinates to logcat in release builds.
      if (kDebugMode) {
        debugPrint(
          '[CUSTOMER_GPS] received pilot pos: ${next.latitude}, ${next.longitude}, '
          'heading: ${_ride['lastPilotHeading']}',
        );
      }
      _pilot.update([
        VehicleFix(
          id: _pilotId,
          position: next,
          vehicleType: _vehicleType,
          heading: (_ride['lastPilotHeading'] as num?)?.toDouble(),
          at: DateTime.tryParse('${_ride['lastPilotLocationAt']}'),
        ),
      ]);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _insetSettle?.cancel();
    _nearby.stop();
    _pulse.dispose();
    _pulseStep.dispose();
    _pilot.dispose();
    _idle.dispose();
    super.dispose();
  }

  /// What the rider cares about now: pilot → pickup before the trip, pilot → drop during it.
  List<LatLng> _focusPoints() {
    final s = _status;
    final pilot = _shown;
    if (s == 'in_progress') return [?pilot, ?_drop];
    if (s == 'pilot_assigned' || s == 'pilot_arriving' || s == 'pilot_arrived')
      return [?pilot, ?_pickup];
    return _route;
  }

  Future<void> _fit({bool force = false}) async {
    if (_map == null || (_userMoved && !force)) return;
    final pts = _focusPoints();
    if (pts.isEmpty) return;
    _fittedFor = _status;
    _fitInset = widget.bottomInset;
    _programmaticMove = true;
    try {
      await _map!.animateCamera(
        pts.length == 1
            ? CameraUpdate.newLatLngZoom(pts.first, 16)
            : CameraUpdate.newLatLngBounds(Geo.bounds(pts), 64),
      );
    } catch (_) {
      // not laid out yet
    } finally {
      _programmaticMove = false;
    }
    if (force && mounted) setState(() => _userMoved = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final icons = ref
        .watch(
          mapMarkerIconsProvider(
            MarkerPalette(
              dpr: MediaQuery.devicePixelRatioOf(context),
              pickup: colors.pickupGreen,
              drop: colors.dropRed,
              pilot: colors.brandAccent,
            ),
          ),
        )
        .valueOrNull;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final s = _status;
    final route = _route;
    final googleRoute = (_ride['routePolyline'] as String?)?.isNotEmpty == true;
    final polylines = <Polyline>{
      if (route.length >= 2)
        Polyline(
          polylineId: const PolylineId('route'),
          points: route,
          width: 5,
          color: colors.brandAccent.withValues(
            alpha: s == 'in_progress' ? 1 : 0.55,
          ),
          patterns: googleRoute
              ? const []
              : [PatternItem.dash(18), PatternItem.gap(10)],
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
    };
    final pad = EdgeInsets.fromLTRB(
      24,
      24 + widget.topInset,
      24,
      24 + widget.bottomInset,
    );

    // Markers / pulse change many times a second: only this builder re-runs, not the page.
    Widget mapLayer() => ListenableBuilder(
      listenable: Listenable.merge([
        _pilot.revision,
        _idle.revision,
        _pulseStep,
      ]),
      builder: (context, _) {
        final showPilot =
            _shown != null &&
            !_searching(s) &&
            s != 'completed' &&
            s != 'paid' &&
            !(s?.startsWith('cancelled') ?? false);
        final markers = <Marker>{
          if (icons != null && _pickup != null && s != 'in_progress')
            Marker(
              markerId: const MarkerId('pickup'),
              position: _pickup!,
              icon: icons.pickupDot,
              anchor: const Offset(0.5, 0.5),
            ),
          if (icons != null && _drop != null)
            Marker(
              markerId: const MarkerId('drop'),
              position: _drop!,
              icon: icons.dropSquare,
              anchor: const Offset(0.5, 0.5),
            ),
          if (showPilot)
            ..._pilot.markers(
              iconFor: (t) => VehicleMarkerFactory.cached(t, dpr),
              idPrefix: 'pilot_',
              zIndex: 3,
            ),
          if (_searching(s))
            ..._idle.markers(
              iconFor: (t) => VehicleMarkerFactory.cached(t, dpr),
              zIndex: 1,
            ),
        };
        return PrilaMap(
          initialTarget: _shown ?? _pickup ?? kLaunchCityCenter,
          initialZoom: 15,
          markers: markers,
          circles: _pulseCircles(colors.brandAccent),
          polylines: polylines,
          // The sheet height is the bottom padding: newLatLngBounds / centring use the visible area.
          padding: pad,
          onMapCreated: (c) {
            _map = c;
            _fit(force: true);
          },
          onCameraMoveStarted: () {
            if (!_programmaticMove && !_userMoved) {
              setState(() => _userMoved = true);
            }
          },
        );
      },
    );

    return Stack(
      children: [
        Positioned.fill(child: mapLayer()),
        if (_userMoved)
          Positioned(
            right: 12,
            bottom: 12 + widget.bottomInset,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgPrimary,
                shape: BoxShape.circle,
                boxShadow: colors.floatingShadow,
              ),
              child: IconButton(
                tooltip: l10n.recenter,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(LucideIcons.locateFixed, color: colors.textPrimary),
                onPressed: () => _fit(force: true),
              ),
            ),
          ),
      ],
    );
  }
}
