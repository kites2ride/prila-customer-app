import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/core/widgets/prila_map.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/l10n/app_localizations.dart';

/// "Set on map": the map moves under a fixed centre pin. One reverse-geocode per
/// settle (debounced; backend caches ~11 m cells) — never while the finger is moving.
class PinPickerPage extends ConsumerStatefulWidget {
  const PinPickerPage({super.key, required this.end});
  final TripEnd end;

  @override
  ConsumerState<PinPickerPage> createState() => _PinPickerPageState();
}

enum _AddrState { idle, loading, ok, failed }

class _PinPickerPageState extends ConsumerState<PinPickerPage> {
  static const _settleDelay = Duration(milliseconds: 450);

  GoogleMapController? _map;

  /// Measured height of the bottom sheet: drives the map padding, the centre pin and the locate button.
  final _sheetKey = GlobalKey();
  var _sheetH = 200.0;

  void _measureSheet() {
    final h = _sheetKey.currentContext?.size?.height;
    if (h != null && mounted && (h - _sheetH).abs() > 1) {
      setState(() => _sheetH = h);
    }
  }

  late LatLng _target;
  var _moving = false;
  Timer? _settle;
  CancelToken? _inflight;
  String? _address;
  var _addr = _AddrState.idle;

  /// True while Confirm resolves the exact pin (up to 4 s): the button spins and ignores repeat taps.
  var _confirming = false;

  @override
  void initState() {
    super.initState();
    final d = ref.read(bookingDraftProvider);
    final existing = widget.end == TripEnd.pickup ? d.pickup : d.drop;
    _target = existing?.latLng ?? d.pickup?.latLng ?? kLaunchCityCenter;
    if (existing != null) {
      _address = existing.address.isNotEmpty ? existing.address : existing.name;
      _addr = _AddrState.ok;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _lookup());
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _inflight?.cancel();
    super.dispose();
  }

  void _onMoveStarted() {
    _settle?.cancel();
    _inflight?.cancel();
    setState(() {
      _moving = true;
      _addr = _AddrState.loading;
    });
  }

  void _onIdle() {
    setState(() => _moving = false);
    _settle?.cancel();
    _settle = Timer(_settleDelay, _lookup);
  }

  Future<void> _lookup() async {
    _inflight?.cancel();
    final token = CancelToken();
    _inflight = token;
    setState(() => _addr = _AddrState.loading);
    try {
      final a = await ref
          .read(placesRepositoryProvider)
          .reverse(_target.latitude, _target.longitude, cancelToken: token);
      if (!mounted || token.isCancelled) return;
      setState(() {
        _address = a;
        _addr = a == null ? _AddrState.failed : _AddrState.ok;
      });
    } catch (_) {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _address = null;
        _addr = _AddrState.failed;
      });
    }
  }

  Future<void> _goToMyLocation() async {
    final loc = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    if (loc is LocationOk) {
      await _map?.animateCamera(CameraUpdate.newLatLngZoom(loc.position, 17));
    } else {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.locationNeeded)));
    }
  }

  Future<void> _confirm() async {
    if (_confirming) return;
    final l10n = AppLocalizations.of(context);
    var addr = _addr == _AddrState.ok ? (_address ?? '') : '';
    if (addr.isEmpty) {
      // The pin moved (or the lookup failed): resolve this exact spot before saving it.
      setState(() => _confirming = true);
      try {
        addr =
            await ref
                .read(placesRepositoryProvider)
                .reverse(_target.latitude, _target.longitude)
                .timeout(const Duration(seconds: 4)) ??
            '';
      } catch (_) {
        addr = '';
      }
      if (!mounted) return;
      setState(() => _confirming = false);
    }
    if (addr.isEmpty) {
      // Never save a placeholder like "Pinned location": ask the rider to nudge the pin instead.
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.addressRetry)));
      return;
    }
    // Name = first part of the address ("Nayeem Nagar, Hanamkonda" → "Nayeem Nagar").
    final name = addr.split(',').first.trim();
    ref
        .read(bookingDraftProvider.notifier)
        .setPoint(
          widget.end,
          PlacePoint(
            name: name,
            address: addr,
            lat: _target.latitude,
            lng: _target.longitude,
          ),
        );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final isPickup = widget.end == TripEnd.pickup;
    final pinColor = isPickup ? colors.pickupGreen : colors.dropRed;
    final text = Theme.of(context).textTheme;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureSheet());

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: PrilaMap(
              initialTarget: _target,
              initialZoom: 17,
              myLocationEnabled: true,
              padding: EdgeInsets.only(bottom: _sheetH),
              onMapCreated: (c) => _map = c,
              onCameraMoveStarted: _onMoveStarted,
              onCameraMove: (p) => _target = p.target,
              onCameraIdle: _onIdle,
            ),
          ),
          // Fixed centre pin (lifts while dragging). Bottom padding keeps it above the sheet.
          Positioned.fill(
            bottom: _sheetH,
            child: IgnorePointer(
              child: Center(
                child: AnimatedSlide(
                  // Lifts while the map moves; lands with a small bounce when it stops.
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : Duration(milliseconds: _moving ? 160 : 320),
                  curve: _moving ? Curves.easeOut : Curves.bounceOut,
                  offset: Offset(0, _moving ? -0.62 : -0.5),
                  child: _CenterPin(color: pinColor, lifted: _moving),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(PrilaSpace.md),
              child: _RoundButton(
                icon: LucideIcons.arrowLeft,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => context.pop(false),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: _sheetH + 16,
            child: _RoundButton(
              icon: LucideIcons.locateFixed,
              tooltip: l10n.myLocation,
              onTap: _goToMyLocation,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: DecoratedBox(
              key: _sheetKey,
              decoration: BoxDecoration(
                color: colors.bgPrimary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(PrilaRadius.sheet),
                ),
                border: Border(top: BorderSide(color: colors.borderDefault)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    PrilaSpace.lg,
                    PrilaSpace.lg,
                    PrilaSpace.lg,
                    PrilaSpace.lg,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPickup ? l10n.setPickupTitle : l10n.setDropTitle,
                        style: text.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: TripDot(
                              color: pinColor,
                              size: 12,
                              square: !isPickup,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              // Fade "Finding address" <-> the result instead of a hard swap.
                              child: AnimatedSwitcher(
                                duration:
                                    MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : PrilaMotion.fast,
                                switchInCurve: PrilaMotion.curve,
                                switchOutCurve: PrilaMotion.curve,
                                layoutBuilder: (current, previous) => Stack(
                                  alignment: AlignmentDirectional.topStart,
                                  children: [...previous, ?current],
                                ),
                                child: switch (_addr) {
                                  _AddrState.loading || _AddrState.idle => Text(
                                    l10n.findingAddress,
                                    key: const ValueKey('addr-loading'),
                                    style: text.bodyLarge?.copyWith(
                                      color: colors.textMuted,
                                    ),
                                  ),
                                  _AddrState.ok => Text(
                                    _address ?? '',
                                    key: ValueKey('addr-ok:${_address ?? ''}'),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodyLarge,
                                  ),
                                  _AddrState.failed => Text(
                                    l10n.addressUnavailable,
                                    key: const ValueKey('addr-failed'),
                                    maxLines: 2,
                                    style: text.bodyMedium?.copyWith(
                                      color: colors.textMuted,
                                    ),
                                  ),
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      PrilaButton(
                        label: isPickup ? l10n.confirmPickup : l10n.confirmDrop,
                        onPressed: _moving ? null : _confirm, // PrilaButton ignores taps while loading
                        loading: _confirming,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.color, this.lifted = false});
  final Color color;

  /// While lifted the ground shadow shrinks and fades, so the pin reads as floating.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Floating over the live map: the only place a soft shadow is allowed.
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: c.bgPrimary, width: 3),
            boxShadow: c.floatingShadow,
          ),
          child: Center(
            child: CircleAvatar(radius: 5, backgroundColor: c.bgPrimary),
          ),
        ),
        Container(width: 3, height: 16, color: color),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: lifted ? 6 : 10,
          height: 4,
          decoration: BoxDecoration(
            color: c.textPrimary.withValues(alpha: lifted ? 0.1 : 0.2),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgPrimary,
        shape: BoxShape.circle,
        boxShadow: colors.floatingShadow,
      ),
      child: IconButton(
        tooltip: tooltip,
        iconSize: 24,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(icon),
        onPressed: onTap,
      ),
    );
  }
}
