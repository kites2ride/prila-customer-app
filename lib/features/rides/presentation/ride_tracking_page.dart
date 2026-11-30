import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/flip_card.dart';
import 'package:customer/core/widgets/location_pair_tile.dart';
import 'package:customer/core/widgets/pilot_info_card.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/rides/domain/fare_boost.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/domain/ride_view.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/ride_complete_view.dart';
import 'package:customer/features/rides/presentation/ride_map.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/features/rides/presentation/cancel_ride_sheets.dart';

class RideTrackingPage extends ConsumerStatefulWidget {
  const RideTrackingPage({super.key, required this.rideId});
  final String rideId;

  @override
  ConsumerState<RideTrackingPage> createState() => _RideTrackingPageState();
}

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
  Future<void> _cancel(Map<String, dynamic>? ride) async {
    final status = ride?['status'] as String?;
    final searching = status == 'searching' || status == 'requested';
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final phone = ((ride?['pilot'] as Map?)?['phone'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9+]'), '');

    final outcome = searching
        ? await showCancelSearchingSheet(context, rideId: widget.rideId)
        : await showCancelAssignedSheet(
            context,
            rideId: widget.rideId,
            feePaise: (ride?['cancelFeePaise'] as num?)?.toInt() ?? 0,
            // The pilot's number is never sent to the rider app today, so the button only shows if the API adds one.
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(rideSessionProvider);
    ref.listen(rideSessionProvider, (_, next) {
      final r = next.valueOrNull;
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
    final fare = (ride?['fare'] as Map?)?.cast<String, dynamic>();
    final terminal = const {
      'completed',
      'paid',
      'cancelled_by_rider',
      'cancelled_by_pilot',
      'cancelled_by_system',
      'no_pilot_found',
    }.contains(status);
    final canCancel = !terminal && status != 'in_progress';
    final isSearching = status == 'searching' || status == 'requested';
    final reassigned = isReassignedSearch(ride);
    final pilot = (ride?['pilot'] as Map?)?.cast<String, dynamic>();
    final payAt = ride?['serviceType'] == 'parcel'
        ? PayAt.fromJson(ride?['payAt'])
        : null;
    final fareText = inrExact(fare?['totalPaise'] as num?);

    final shareButton = (!isSearching && !terminal)
        ? _FloatingCircleButton(
            tooltip: l10n.shareTrip,
            icon: LucideIcons.share2,
            onPressed: () async {
              final share = await ref
                  .read(devicesRepositoryProvider)
                  .createShare(widget.rideId);
              final path = share?['path']?.toString();
              if (path != null && context.mounted) {
                await Clipboard.setData(ClipboardData(text: path));
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.shareTripCopied)));
                }
              }
            },
          )
        : null;
    final closeButton = _FloatingCircleButton(
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      icon: LucideIcons.x,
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
                    fare: fare,
                    fareText: fareText,
                    payAt: payAt,
                    shakti: ride?['shakti'] == true,
                    pilot: (pilot != null && !isSearching && !terminal)
                        ? pilot
                        : null,
                    pickup: stripPlusCode(
                      (ride?['pickup'] as Map?)?['name']?.toString() ?? '—',
                    ),
                    drop: stripPlusCode(
                      (ride?['drop'] as Map?)?['name']?.toString() ?? '—',
                    ),
                    actions: [
                      if (canCancel)
                        PrilaButton(
                          kind: PrilaButtonKind.destructive,
                          label: l10n.cancelRide,
                          onPressed: _busy ? null : () => _cancel(ride),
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
                      Positioned(left: 12, top: topPad + 8, child: closeButton),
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
                          child: panel,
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
    required this.fare,
    required this.fareText,
    required this.payAt,
    required this.shakti,
    required this.pilot,
    required this.pickup,
    required this.drop,
    required this.actions,
    this.message,
    this.boostBar,
  });

  final String statusLabel;
  final String? etaText;
  final bool isSearching;

  /// One calm sentence under the headline (for example "all pilots are busy").
  final String? message;

  /// "Raise your fare" buttons (only after "no pilots nearby").
  final Widget? boostBar;
  final bool reassigned;
  final String? otp;
  final Map<String, dynamic>? fare;
  final String fareText;
  final PayAt? payAt;
  final bool shakti;
  final Map<String, dynamic>? pilot;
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
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(statusLabel, style: text.titleLarge),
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
                  child: Text(
                    etaText!,
                    style: text.titleSmall?.copyWith(color: c.textOnDark),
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
            const SizedBox(height: PrilaSpace.sm),
            Text(
              l10n.searchingPilots,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: PrilaSpace.md),
            // Isolated repaint: this bar animates forever, the rest of the sheet must not repaint with it.
            // Reduced motion (system "remove animations"): show a static bar instead of the endless sweep.
            ExcludeSemantics(
              child: RepaintBoundary(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: MediaQuery.disableAnimationsOf(context)
                        ? 0.35
                        : null,
                    minHeight: 4,
                    color: c.brandAccent,
                    backgroundColor: c.borderDefault,
                  ),
                ),
              ),
            ),
          ],
          if (pilot != null) ...[
            const SizedBox(height: PrilaSpace.md),
            PilotInfoCard(pilot: pilot!),
          ],
          if (hasOtp) ...[
            const SizedBox(height: PrilaSpace.md),
            _OtpFlipCard(otp: otp!, pilot: pilot, otpLabel: l10n.shareOtp),
          ],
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
                          Text(fareText, style: text.titleLarge),
                      ],
                    ),
                  ),
                ],
                if (shakti) ...[
                  const SizedBox(height: PrilaSpace.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      label: Text(l10n.shaktiCaptainBadge),
                      avatar: const Icon(LucideIcons.shieldCheck, size: 16),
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
  });
  final String otp;
  final Map<String, dynamic>? pilot;
  final String otpLabel;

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
        child: FlipCard(front: front, back: back, flipped: _flipped),
      ),
    );
  }
}
