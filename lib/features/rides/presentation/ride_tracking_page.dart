import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/widgets/rive_hero.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/flip_card.dart';
import 'package:customer/core/widgets/location_pair_tile.dart';
import 'package:customer/core/widgets/pilot_info_card.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/places/domain/place_display.dart';
import 'package:customer/core/widgets/dynamic_ad_banner.dart';
import 'package:customer/core/widgets/searching_widgets.dart';
import 'package:customer/features/ads/domain/ad_banner.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/rides/domain/fare_boost.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/safety/presentation/refresh_pin_button.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/domain/ride_view.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/ride_complete_view.dart';
import 'package:customer/features/rides/presentation/pilot_wait_strip.dart';
import 'package:customer/features/rides/presentation/ride_map.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/features/safety/share_trip.dart';
import 'package:customer/features/safety/application/sos_session.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/rides/presentation/cancel_ride_sheets.dart';

class RideTrackingPage extends ConsumerStatefulWidget {
  const RideTrackingPage({super.key, required this.rideId});
  final String rideId;

  @override
  ConsumerState<RideTrackingPage> createState() => _RideTrackingPageState();
}

const _terminalStatuses = {
  'completed',
  'paid',
  'cancelled_by_rider',
  'cancelled_by_pilot',
  'cancelled_by_system',
  'no_pilot_found',
};

class _RideTrackingPageState extends ConsumerState<RideTrackingPage> {
  var _busy = false;
  var _noShaktiSheetShown = false;

  /// Strict Shakti found nobody: offer an explicit choice, never a silent switch to any Captain.
  Future<void> _showNoShaktiSheet(Map<String, dynamic> ride) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.noShaktiTitle,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              PrilaButton(
                label: l10n.tryShaktiAgain,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
              const SizedBox(height: 10),
              PrilaButton(
                kind: PrilaButtonKind.secondary,
                label: l10n.bookAnyCaptain,
                onPressed: () => Navigator.of(ctx).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted)
      return; // dismissed: stays on the no-Captain panel, still Shakti
    _searchAgain(ride, shakti: choice);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(rideSessionProvider.notifier).watch(widget.rideId);
    });
  }

  /// Stage 1 (still searching): quick confirm. Stage 2 (Captain assigned): reason sheet with nudges.
  /// Pilot's number from the API (`pilotPhone`), digits and `+` only. Empty once the trip has started.
  static String _pilotPhone(Map<String, dynamic>? ride) {
    const callable = {'pilot_assigned', 'pilot_arriving', 'pilot_arrived'};
    if (!callable.contains(ride?['status'])) return '';
    return (ride?['pilotPhone'] ?? '').toString().replaceAll(
      RegExp(r'[^0-9+]'),
      '',
    );
  }

  Future<void> _callPilot(String phone) async {
    final messenger = ScaffoldMessenger.of(context);
    final msg = AppLocalizations.of(context).helpUnavailable;
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _cancel(Map<String, dynamic>? ride) async {
    final status = ride?['status'] as String?;
    final searching = status == 'searching' || status == 'requested';
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final phone = _pilotPhone(ride);

    final outcome = searching
        ? await showCancelSearchingSheet(context, rideId: widget.rideId)
        : await showCancelAssignedSheet(
            context,
            rideId: widget.rideId,
            feePaise: (ride?['cancelFeePaise'] as num?)?.toInt() ?? 0,
            shakthi: ride?['shakthiRequested'] == true,
            // `pilotPhone` comes only while the pilot is on the way to pickup; null hides the button.
            onCallCaptain: phone.isEmpty
                ? null
                : () => launchUrl(Uri(scheme: 'tel', path: phone)),
          );
    if (!mounted) return;
    switch (outcome) {
      case CancelOutcome.none:
        return;
      case CancelOutcome.rematched:
        // Same ride, back to searching: stay on the radar screen.
        await ref.read(rideSessionProvider.notifier).watch(widget.rideId);
      case CancelOutcome.cancelled:
        await ref.read(rideSessionProvider.notifier).refreshActive();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.rideCancelledSnack)),
        );
        if (mounted) context.go('/home');
    }
  }

  /// X / system Back. While we are still searching, leaving must not silently keep a search running
  /// in the background (that is what made a raised fare keep looking after "Back to home"): ask
  /// "Keep searching" or "Cancel ride" first. Any other state just leaves; the ride keeps going.
  void _leave(Map<String, dynamic>? ride) {
    final status = ride?['status'] as String?;
    if (status == 'searching' || status == 'requested') {
      _cancel(ride); // stage-1 sheet: Keep searching (stay here) / Yes, cancel request (then Home)
      return;
    }
    context.go('/home');
  }

  /// "No pilots nearby" → the same trip again: rebuild the booking draft from this ride and land on the
  /// vehicle / fare screen, which fetches fresh fares (the old quote is long gone).
  void _searchAgain(Map<String, dynamic> ride, {bool? shakti}) {
    // Never drops Shakti silently: a Shakti ride retries as Shakti unless the rider taps "any Captain".
    ref.read(shaktiRequestProvider.notifier).state =
        shakti ?? (ride['shakti'] == true);
    PlacePoint? place(Object? raw) {
      if (raw is! Map) return null;
      final c = (raw['location'] as Map?)?['coordinates'];
      if (c is! List || c.length != 2 || c[0] is! num || c[1] is! num)
        return null;
      return PlacePoint(
        name: stripPlusCode((raw['name'] ?? '').toString()),
        address: stripPlusCode((raw['address'] ?? '').toString()),
        lat: (c[1] as num).toDouble(),
        lng: (c[0] as num).toDouble(),
      );
    }

    final router = GoRouter.of(context);
    final pickup = place(ride['pickup']);
    final drop = place(ride['drop']);
    if (pickup == null || drop == null) {
      router.go('/home');
      return;
    }
    final type = (ride['serviceType'] ?? 'bike').toString();
    final services =
        ref.read(bootstrapProvider).valueOrNull?.services ?? const [];
    final name =
        services.where((s) => s.type == type).map((s) => s.name).firstOrNull ??
        type;
    ref.read(bookingDraftProvider.notifier)
      ..start(
        serviceType: type,
        serviceName: name,
        drop: drop,
        resetPickup: true,
      )
      ..setPoint(TripEnd.pickup, pickup);
    router
      ..go('/home')
      ..push('/book/confirm', extra: 'recent');
  }

  /// "+₹20": add to the fare and search again. The server takes the TOTAL extra, validates it against its
  /// own step / cap, re-opens the search and returns the ride; polling then picks the ride back up
  /// (it had stopped at "no pilots nearby").
  Future<void> _boost(int addPaise) async {
    if (_busy) return;
    final current =
        (ref.read(rideSessionProvider).valueOrNull?['boostPaise'] as num?)
            ?.toInt() ??
        0;
    setState(() => _busy = true);
    try {
      await ref
          .read(rideRepositoryProvider)
          .boost(widget.rideId, current + addPaise);
      if (mounted) ref.read(rideSessionProvider.notifier).watch(widget.rideId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is AppFailure
                ? e.message
                : AppLocalizations.of(context).errorGeneric,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The "+₹10 … +₹50" choices, or null when there is nothing to offer.
  Widget? _boostBar(Map<String, dynamic>? ride) {
    final cfg = ref.read(bootstrapProvider).valueOrNull;
    if (cfg == null) return null;
    final options = boostOptions(
      currentPaise: (ride?['boostPaise'] as num?)?.toInt() ?? 0,
      stepPaise: cfg.boostStepPaise,
      maxPaise: cfg.boostMaxPaise,
    );
    if (options.isEmpty) return null;
    return BoostBar(options: options, busy: _busy, onPick: _boost);
  }

  String _statusLabel(AppLocalizations l10n, String? status) {
    switch (status) {
      case 'requested':
      case 'searching':
        return l10n.statusSearching;
      case 'pilot_assigned':
      case 'pilot_arriving':
        return l10n.statusPilotComing;
      case 'pilot_arrived':
        return l10n.statusPilotArrived;
      case 'in_progress':
        return l10n.statusInProgress;
      case 'completed':
      case 'paid':
        return l10n.statusCompleted;
      case 'no_pilot_found':
        return l10n.statusNoPilot;
      default:
        if (status?.startsWith('cancelled') == true)
          return l10n.statusCancelled;
        return status ?? '—';
    }
  }

  /// One medium haptic when the Captain arrives and when the trip completes. Only for a change we watched
  /// happen (same ride, live status before), never when opening a ride that is already arrived / finished.
  void _buzzOnMilestone(
    Map<String, dynamic>? before,
    Map<String, dynamic>? now,
  ) {
    final from = before?['status'] as String?;
    final to = now?['status'] as String?;
    if (from == null || to == null || from == to || before?['id'] != now?['id'])
      return;
    if (kTerminalRideStatuses.contains(from)) return;
    if (to == 'pilot_arrived' || to == 'completed' || to == 'paid')
      HapticFeedback.mediumImpact();
  }

  /// Sheet content groups that morph into each other. Assigned → on the way is one group, so the
  /// panel does not flash for every small status step.
  static String? _serviceName(AppLocalizations l10n, Object? type) =>
      switch (type) {
        'bike' => l10n.vehicleBike,
        'auto' => l10n.vehicleAuto,
        'parcel' => l10n.vehicleParcel,
        'logistics' => l10n.vehicleLogistics,
        _ => null,
      };

  static String _phase(String? status, bool searching) {
    if (searching) return 'searching';
    return switch (status) {
      'pilot_assigned' || 'pilot_arriving' => 'assigned',
      'pilot_arrived' => 'arrived',
      'in_progress' => 'trip',
      _ => status ?? 'none',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(rideSessionProvider);
    ref.listen(rideSessionProvider, (prev, next) {
      final r = next.valueOrNull;
      _buzzOnMilestone(prev?.valueOrNull, r);
      // Ride over: SOS mode (live location pings) ends with it.
      if (r != null && _terminalStatuses.contains(r['status'])) {
        ref.read(sosSessionProvider.notifier).stop(rideId: widget.rideId);
      }
      if (r != null &&
          r['status'] == 'no_pilot_found' &&
          r['shakti'] == true &&
          !_noShaktiSheetShown) {
        _noShaktiSheetShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showNoShaktiSheet(r);
        });
      } else if (r != null && r['status'] != 'no_pilot_found') {
        _noShaktiSheetShown = false;
      }
    });
    final ride = async.valueOrNull;
    final status = ride?['status'] as String?;
    final otp = ride?['startOtp'] as String?;
    final perRideOtp =
        ref.watch(bootstrapProvider).valueOrNull?.differentRideOtpPerRide ??
        false;
    final fare = (ride?['fare'] as Map?)?.cast<String, dynamic>();
    final terminal = _terminalStatuses.contains(status);
    final canCancel = !terminal && status != 'in_progress';
    final isSearching = status == 'searching' || status == 'requested';
    final reassigned = isReassignedSearch(ride);
    final pilot = (ride?['pilot'] as Map?)?.cast<String, dynamic>();
    final payAt = ride?['serviceType'] == 'parcel'
        ? PayAt.fromJson(ride?['payAt'])
        : null;
    final fareText = inrExact(fare?['totalPaise'] as num?);
    final pilotPhone = _pilotPhone(ride);
    // SOS stays one slide away for the whole live trip (pilot assigned -> trip in progress).
    final showSos = const {
      'pilot_assigned',
      'pilot_arriving',
      'pilot_arrived',
      'in_progress',
    }.contains(status);

    final shareButton = (!isSearching && !terminal)
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _FloatingCircleButton(
                tooltip: l10n.helpTitle,
                icon: LucideIcons.circleHelp,
                onPressed: () => HelpRouter.open(
                  context,
                  HelpContext.activeRide(widget.rideId),
                ),
              ),
              const SizedBox(height: 8),
              _FloatingCircleButton(
                tooltip: l10n.shareTrip,
                icon: LucideIcons.share2,
                onPressed: () => shareLiveTrip(context, ref, widget.rideId),
              ),
            ],
          )
        : null;
    // Leaving keeps the ride running (Home resumes it), so this is a back arrow, never an X that looks like
    // "cancel". While searching it is hidden: the sheet's Cancel ride is the one place to quit, and system
    // Back still asks Keep searching / Cancel ride.
    final closeButton = isSearching
        ? null
        : _FloatingCircleButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: LucideIcons.arrowLeft,
            onPressed: () => _leave(ride),
          );

    // Back = same as the X: while searching it asks Keep searching / Cancel ride; otherwise it leaves
    // the screen and the ride keeps running (Home resumes it). Never exits the app when opened with go().
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(ride);
      },
      child: Scaffold(
        // Cancel-reason sheet keyboard must not resize the live map every frame.
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Positioned.fill(
              child: async.when(
                loading: () => const SafeArea(child: ShimmerLoader(lines: 6)),
                error: (e, _) => Center(child: Text(e.toString())),
                data: (_) {
                  // Trip finished: a dedicated "pay this amount" screen instead of the live map.
                  if (ride != null &&
                      (status == 'completed' || status == 'paid')) {
                    return RideCompleteView(
                      ride: ride,
                      // Already rated → no second prompt.
                      onRate: ride['riderRating'] == null
                          ? () => context.push('/ride/${widget.rideId}/rate')
                          : null,
                      onDone: () => context.go('/home'),
                      adBanner: const DynamicAdBanner(slot: AdSlot.postRide),
                    );
                  }
                  final etaSec = (ride?['pickupEtaSec'] as num?)?.toInt();
                  final showEta =
                      etaSec != null &&
                      (status == 'pilot_assigned' ||
                          status == 'pilot_arriving');
                  final panel = RidePanel(
                    statusLabel: _statusLabel(l10n, status),
                    etaText: showEta
                        ? l10n.pilotEtaMin(
                            '${(etaSec / 60).ceil().clamp(1, 99)}',
                          )
                        : null,
                    isSearching: isSearching,
                    message: status == 'no_pilot_found'
                        ? l10n.noPilotsBody
                        : null,
                    boostBar: status == 'no_pilot_found'
                        ? _boostBar(ride)
                        : null,
                    reassigned: reassigned,
                    otp: otp,
                    onPinUpdated: (otp != null && !terminal && status != 'in_progress')
                        ? (pin) {
                            final session = ref.read(rideSessionProvider.notifier);
                            final cur = ref.read(rideSessionProvider).valueOrNull;
                            if (cur != null) session.applySnapshot({...cur, 'startOtp': pin});
                            session.refreshActive();
                          }
                        : null,
                    otpLabel: perRideOtp
                        ? l10n.rideOtpLabel
                        : l10n.ridePinLabel,
                    otpCaption: perRideOtp ? null : l10n.ridePinCaption,
                    fare: fare,
                    fareText: fareText,
                    payAt: payAt,
                    shakti: ride?['shakti'] == true,
                    pilot: (pilot != null && !isSearching && !terminal)
                        ? pilot
                        : null,
                    pickup: PlaceDisplay.title(
                      (ride?['pickup'] as Map?)?['name']?.toString() ?? '—',
                    ),
                    drop: PlaceDisplay.title(
                      (ride?['drop'] as Map?)?['name']?.toString() ?? '—',
                    ),
                    serviceType: ride?['serviceType']?.toString(),
                    serviceName: _serviceName(l10n, ride?['serviceType']),
                    paymentMethod: ride?['paymentMethod']?.toString(),
                    waitStrip: status == 'pilot_arrived'
                        ? PilotWaitStrip(ride: ride)
                        : null,
                    onCallPilot: pilotPhone.isEmpty
                        ? null
                        : () => _callPilot(pilotPhone),
                    adBanner: (!isSearching && !terminal && pilot != null)
                        ? const DynamicAdBanner(
                            slot: AdSlot.activeRide,
                            dismissible: true,
                          )
                        : null,
                    actions: [
                      // Sponsored, above Cancel; the search text and the Cancel button stay the focus.
                      if (isSearching)
                        const DynamicAdBanner(slot: AdSlot.bookingSearching),
                      if (canCancel || showSos)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (showSos)
                              SosButton(
                                onPressed: () => showSosSheet(
                                  context,
                                  rideId: widget.rideId,
                                  pilotName: pilot?['name'] as String?,
                                  vehicleNumber:
                                      pilot?['vehicleNumber'] as String?,
                                ),
                              ),
                            if (showSos && canCancel)
                              const SizedBox(width: PrilaSpace.md),
                            if (canCancel)
                              Expanded(
                                child: PrilaButton(
                                  // Searching: a quiet outlined button so the focus stays on matching. Still one tap.
                                  kind: isSearching
                                      ? PrilaButtonKind.secondary
                                      : PrilaButtonKind.destructive,
                                  minHeight: isSearching ? 46 : 54,
                                  label: l10n.cancelRide,
                                  onPressed: _busy ? null : () => _cancel(ride),
                                ),
                              ),
                          ],
                        ),
                      if (status == 'no_pilot_found' && ride != null) ...[
                        PrilaButton(
                          pill: true,
                          minHeight: 52,
                          label: l10n.searchAgain,
                          onPressed: () => _searchAgain(ride),
                        ),
                        PrilaButton(
                          pill: true,
                          minHeight: 52,
                          kind: PrilaButtonKind.secondary,
                          label: l10n.backHome,
                          onPressed: () => context.go('/home'),
                        ),
                      ],
                    ],
                  );
                  if (ride == null) return PrilaMaxWidth(child: panel);

                  final size = MediaQuery.sizeOf(context);
                  final topPad = MediaQuery.paddingOf(context).top;
                  // Wide screens / landscape: map and details side by side.
                  if (size.width >= PrilaBreakpoints.medium + 120) {
                    return Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: RideMap(
                                  ride: ride,
                                  topInset: topPad + 56,
                                ),
                              ),
                              if (closeButton != null)
                                Positioned(
                                  left: 12,
                                  top: topPad + 8,
                                  child: closeButton,
                                ),
                              if (shareButton != null)
                                Positioned(
                                  right: 12,
                                  top: topPad + 8,
                                  child: shareButton,
                                ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 440,
                          child: SafeArea(
                            child: SingleChildScrollView(child: panel),
                          ),
                        ),
                      ],
                    );
                  }
                  // Phones: full-screen map, compact sheet floating over its bottom (Rapido / Uber style).
                  final sheetShare = isSearching
                      ? 0.38
                      : (pilot != null ? 0.52 : 0.42);
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: RideMap(
                          ride: ride,
                          topInset: topPad + 56,
                          bottomInset: (size.height * sheetShare).clamp(
                            240.0,
                            460.0,
                          ),
                        ),
                      ),
                      if (closeButton != null)
                        Positioned(
                          left: 12,
                          top: topPad + 8,
                          child: closeButton,
                        ),
                      if (shareButton != null)
                        Positioned(
                          right: 12,
                          top: topPad + 8,
                          child: shareButton,
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _FloatingSheet(
                          maxHeight: size.height * 0.62,
                          child: _PhaseSwitcher(
                            phase: _phase(status, isSearching),
                            child: panel,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (ref.watch(rideReconnectingProvider))
              Positioned(
                left: 0,
                right: 0,
                top: MediaQuery.paddingOf(context).top + 8,
                child: const Center(child: _ReconnectingBanner()),
              ),
          ],
        ),
      ),
    );
  }
}

/// Small flat pill shown while live updates are failing; clears on the next good poll.
class _ReconnectingBanner extends StatelessWidget {
  const _ReconnectingBanner();

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: c.warnSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.warnAccent.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.wifiOff, size: 14, color: c.warnAccent),
            const SizedBox(width: 6),
            Text(
              AppLocalizations.of(context).reconnecting,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: c.warnAccent, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round white button floating over the map (back / share).
class _FloatingCircleButton extends StatelessWidget {
  const _FloatingCircleButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        shape: BoxShape.circle,
        boxShadow: c.floatingShadow,
      ),
      child: IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Icon(icon, color: c.textPrimary),
        onPressed: onPressed,
      ),
    );
  }
}

/// Bottom sheet that floats over the map: rounded top, grabber, shadow (allowed over maps).
class _FloatingSheet extends StatelessWidget {
  const _FloatingSheet({required this.child, required this.maxHeight});
  final Widget child;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(PrilaRadius.sheet),
        ),
        boxShadow: c.floatingShadow,
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            // Height follows the content smoothly when the ride moves to the next state.
            child: AnimatedSize(
              duration: PrilaMotion.normal,
              curve: PrilaMotion.curve,
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cross-fades the ride panel when the ride moves to a new phase (searching → assigned → arrived → trip).
/// Fast (180 ms), fade only. The incoming panel sits on top and is tappable at once, so Cancel / SOS never wait.
class _PhaseSwitcher extends StatelessWidget {
  const _PhaseSwitcher({required this.phase, required this.child});
  final String phase;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (PrilaMotion.reduced(context)) return child;
    return AnimatedSwitcher(
      duration: PrilaMotion.fast,
      switchInCurve: PrilaMotion.curve,
      switchOutCurve: PrilaMotion.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey(phase), child: child),
    );
  }
}

/// Everything the rider needs in one glance: state → who → OTP → route → fare → one action.
/// Public so its layout can be tested without the native map.
class RidePanel extends StatelessWidget {
  const RidePanel({
    required this.statusLabel,
    required this.etaText,
    required this.isSearching,
    required this.reassigned,
    required this.otp,
    this.onPinUpdated,
    this.otpLabel,
    this.otpCaption,
    required this.fare,
    required this.fareText,
    required this.payAt,
    required this.shakti,
    required this.pilot,
    required this.pickup,
    required this.drop,
    required this.actions,
    this.onCallPilot,
    this.message,
    this.boostBar,
    this.serviceType,
    this.serviceName,
    this.paymentMethod,
    this.adBanner,
    this.waitStrip,
  });

  /// Free-wait / waiting-charge strip (pilot arrived only), under the pilot card.
  final Widget? waitStrip;

  /// Optional sponsored banner (ACTIVE_RIDE), shown under the pilot / OTP cards.
  final Widget? adBanner;

  /// Booked service (icon + name pill on the searching header) and how the rider pays.
  final String? serviceType;
  final String? serviceName;
  final String? paymentMethod;

  final String statusLabel;
  final String? etaText;
  final bool isSearching;

  /// One calm sentence under the headline (for example "all pilots are busy").
  final String? message;

  /// "Raise your fare" buttons (only after "no pilots nearby").
  final Widget? boostBar;
  final bool reassigned;
  final String? otp;

  /// Set only before the trip starts: shows "Refresh PIN" and receives the new PIN.
  final ValueChanged<String>? onPinUpdated;

  /// "Ride PIN" / "Ride OTP" (admin mode). Null → the generic share-OTP sentence.
  final String? otpLabel;
  final String? otpCaption;
  final Map<String, dynamic>? fare;
  final String fareText;
  final PayAt? payAt;
  final bool shakti;
  final Map<String, dynamic>? pilot;

  /// Call the pilot (assigned / arrived only); null hides the button.
  final VoidCallback? onCallPilot;
  final String pickup;
  final String drop;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final hasOtp = otp != null && otp!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reassigned)
            Container(
              margin: const EdgeInsets.only(bottom: PrilaSpace.md),
              padding: const EdgeInsets.all(PrilaSpace.md),
              decoration: BoxDecoration(
                color: c.bgSecondary,
                borderRadius: BorderRadius.circular(PrilaRadius.input),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.refreshCw, color: c.textPrimary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.pilotCancelledFinding,
                      style: text.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          // State headline (+ pilot ETA on the right once assigned).
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: isSearching
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(
                              l10n.findingYourPilot,
                              style: text.titleLarge,
                            ),
                          ),
                          const SizedBox(height: 2),
                          RotatingStatusText(
                            messages: [
                              l10n.searchStatusContacting,
                              l10n.searchStatusClosest,
                              l10n.searchStatusAlmost,
                            ],
                            style: text.bodyMedium?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(statusLabel, style: text.titleLarge),
                      ),
              ),
              if (isSearching && serviceType != null && serviceName != null)
                Padding(
                  padding: const EdgeInsets.only(left: PrilaSpace.sm),
                  child: _ServicePill(
                    icon: serviceIcon(serviceType!),
                    label: serviceName!,
                    tint: c.serviceTint(serviceType!),
                  ),
                ),
              if (etaText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PrilaSpace.md,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.brandDark,
                    borderRadius: BorderRadius.circular(PrilaRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PrilaPulseDot(size: 6), // live ETA
                      const SizedBox(width: 2),
                      Text(
                        etaText!,
                        style: text.titleSmall?.copyWith(color: c.textOnDark),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (message != null) ...[
            const SizedBox(height: PrilaSpace.sm),
            Text(
              message!,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
          ],
          if (boostBar != null) ...[
            const SizedBox(height: PrilaSpace.lg),
            boostBar!,
          ],
          if (isSearching) ...[
            // assets/rive/searching.riv (optional hero). Nothing shows if it is missing; the bar below stays.
            const RiveHero(
              asset: 'assets/rive/searching.riv',
              fallback: SizedBox.shrink(),
              loadedHeight: 96,
            ),
            const SizedBox(height: PrilaSpace.md),
            // Isolated repaint inside; static under reduce-motion.
            const PrilaSweepBar(),
          ],
          if (pilot != null) ...[
            const SizedBox(height: PrilaSpace.md),
            PilotInfoCard(pilot: pilot!, shakti: shakti, onCall: onCallPilot),
          ],
          if (waitStrip != null) waitStrip!,
          if (hasOtp) ...[
            const SizedBox(height: PrilaSpace.md),
            _OtpFlipCard(
              otp: otp!,
              pilot: pilot,
              otpLabel: otpLabel ?? l10n.shareOtp,
              otpCaption: otpCaption,
            ),
            if (onPinUpdated != null) ...[
              const SizedBox(height: PrilaSpace.sm),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: RefreshPinButton(onUpdated: onPinUpdated!),
              ),
            ],
          ],
          if (adBanner != null) adBanner!,
          const SizedBox(height: PrilaSpace.md),
          // Route + fare share one flat card so the sheet stays short.
          Container(
            padding: const EdgeInsets.all(PrilaSpace.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PrilaRadius.card),
              border: Border.all(color: c.borderDefault),
            ),
            child: Column(
              children: [
                Semantics(
                  container: true,
                  label: '${l10n.pickup}: $pickup. ${l10n.drop}: $drop',
                  excludeSemantics: true,
                  child: LocationPairTile(
                    pickupLabel: l10n.pickup,
                    dropLabel: l10n.drop,
                    pickup: pickup,
                    drop: drop,
                  ),
                ),
                if (fare != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: PrilaSpace.md,
                    ),
                    child: Divider(height: 1, color: c.borderDefault),
                  ),
                  if (isSearching && payAt == null)
                    Semantics(
                      container: true,
                      label: '${l10n.estimatedFare}: $fareText',
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          _PayBadge(upi: paymentMethod == 'upi'),
                          const SizedBox(width: PrilaSpace.sm),
                          // Label stacked above the amount, right-aligned: neither can squeeze the other
                          // into a one-letter-per-line column at large font scales or in Telugu.
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  l10n.estimatedFare,
                                  textAlign: TextAlign.end,
                                  style: text.bodyMedium?.copyWith(
                                    color: c.textSecondary,
                                  ),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: PrilaAnimatedAmount(
                                    paise:
                                        (fare!['totalPaise'] as num?)
                                            ?.toInt() ??
                                        0,
                                    format: inrExact,
                                    style: text.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Semantics(
                      container: true,
                      label: payAt == null
                          ? '${l10n.fare}: $fareText'
                          : (payAt == PayAt.pickup
                                ? l10n.payAtPickupLine(fareText)
                                : l10n.payAtDropLine(fareText)),
                      excludeSemantics: true,
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.banknote,
                            size: 20,
                            color: c.pickupGreen,
                          ),
                          const SizedBox(width: PrilaSpace.sm),
                          Expanded(
                            child: Text(
                              payAt == null
                                  ? l10n.fare
                                  : (payAt == PayAt.pickup
                                        ? l10n.payAtPickupLine(fareText)
                                        : l10n.payAtDropLine(fareText)),
                              style: text.bodyMedium,
                            ),
                          ),
                          if (payAt == null)
                            PrilaAnimatedAmount(
                              paise:
                                  (fare!['totalPaise'] as num?)?.toInt() ?? 0,
                              format: inrExact,
                              style: text.titleLarge,
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          for (final a in actions) ...[
            const SizedBox(height: PrilaSpace.md),
            a,
          ],
        ],
      ),
    );
  }
}

/// "Raise your fare to find a pilot faster": one tap per extra amount. Shown after "no pilots nearby".
class BoostBar extends StatelessWidget {
  const BoostBar({
    super.key,
    required this.options,
    required this.busy,
    required this.onPick,
  });

  /// Extra amounts in paise, for example [1000, 2000, 3000].
  final List<int> options;
  final bool busy;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.boostTitle, style: text.titleSmall),
        ),
        const SizedBox(height: 2),
        Text(
          l10n.boostHint,
          style: text.bodySmall?.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: PrilaSpace.md),
        Wrap(
          spacing: PrilaSpace.sm,
          runSpacing: PrilaSpace.sm,
          children: [
            for (final paise in options)
              Semantics(
                button: true,
                enabled: !busy,
                label: l10n.boostChip(inrExact(paise)),
                excludeSemantics: true,
                child: Material(
                  color: c.bgPrimary,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: busy ? c.borderDefault : c.brandDark,
                      width: 1.2,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: busy ? null : () => onPick(paise),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 72,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PrilaSpace.lg,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            l10n.boostChip(inrExact(paise)),
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: busy ? c.textDisabled : c.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The "share this code" card. The OTP is visible by default (no tap needed when the Captain asks for
/// it); tapping flips to the Captain's vehicle and plate, handy when spotting the ride.
class _OtpFlipCard extends StatefulWidget {
  const _OtpFlipCard({
    required this.otp,
    required this.pilot,
    required this.otpLabel,
    this.otpCaption,
  });
  final String otp;
  final Map<String, dynamic>? pilot;
  final String otpLabel;
  final String? otpCaption;

  @override
  State<_OtpFlipCard> createState() => _OtpFlipCardState();
}

class _OtpFlipCardState extends State<_OtpFlipCard> {
  var _flipped = false;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final plate = formatVehicleNumber(
      widget.pilot?['vehicleNumber'] as String?,
    );
    final name = (widget.pilot?['name'] as String?)?.trim();
    final canFlip = plate.isNotEmpty;

    Widget face(Widget child) => Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
      ),
      child: child,
    );

    final front = face(
      Row(
        children: [
          Icon(LucideIcons.keyRound, size: 20, color: c.textSecondary),
          const SizedBox(width: PrilaSpace.md),
          Expanded(child: Text(widget.otpLabel, style: text.bodySmall)),
          const SizedBox(width: PrilaSpace.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: PrilaSpace.lg,
              vertical: PrilaSpace.sm,
            ),
            decoration: BoxDecoration(
              color: c.brandDark,
              borderRadius: BorderRadius.circular(PrilaRadius.input),
            ),
            child: Text(
              widget.otp,
              style: text.headlineMedium?.copyWith(
                fontSize: 22,
                color: c.textOnDark,
                letterSpacing: 6,
              ),
            ),
          ),
          if (canFlip) ...[
            const SizedBox(width: PrilaSpace.sm),
            Icon(LucideIcons.repeat, size: 16, color: c.textMuted),
          ],
        ],
      ),
    );

    final back = face(
      Row(
        children: [
          Icon(LucideIcons.bike, size: 20, color: c.textSecondary),
          const SizedBox(width: PrilaSpace.md),
          Expanded(
            child: Text(
              name?.isNotEmpty == true ? name! : l10n.yourPilot,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall,
            ),
          ),
          const SizedBox(width: PrilaSpace.md),
          Text(
            plate,
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: PrilaSpace.sm),
          Icon(LucideIcons.repeat, size: 16, color: c.textMuted),
        ],
      ),
    );

    return Semantics(
      container: true,
      // Digits spoken one by one ("4 8 2 1"), not "four thousand eight hundred…".
      label: '${widget.otpLabel}: ${widget.otp.split('').join(' ')}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: canFlip ? () => setState(() => _flipped = !_flipped) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FlipCard(front: front, back: back, flipped: _flipped),
            if (widget.otpCaption != null && !_flipped)
              Padding(
                padding: const EdgeInsets.only(
                  top: PrilaSpace.xs,
                  left: PrilaSpace.xs,
                ),
                child: Text(
                  widget.otpCaption!,
                  style: text.labelSmall?.copyWith(color: c.textMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cash / UPI badge next to "Estimated fare".
class _PayBadge extends StatelessWidget {
  const _PayBadge({required this.upi});
  final bool upi;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
        border: Border.all(color: c.borderDefault),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            upi ? LucideIcons.smartphone : LucideIcons.banknote,
            size: 14,
            color: upi ? c.textPrimary : c.pickupGreen,
          ),
          const SizedBox(width: 5),
          Text(
            upi ? l10n.payUpi : l10n.cash,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Booked service (vehicle icon + name) in a tinted pill.
class _ServicePill extends StatelessWidget {
  const _ServicePill({
    required this.icon,
    required this.label,
    required this.tint,
  });
  final IconData icon;
  final String label;
  final ({Color fill, Color border, Color icon}) tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tint.fill,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
        border: Border.all(color: tint.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: tint.icon),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
