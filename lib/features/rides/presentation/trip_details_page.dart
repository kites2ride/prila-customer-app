import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/maps/geo.dart';
import 'package:customer/core/maps/map_markers.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/prila_map.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/support/help_router.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/cancel_ride_sheets.dart' show CancelReason;
import 'package:customer/features/rides/presentation/ride_history_tab.dart';
import 'package:customer/features/rides/presentation/ride_complete_view.dart';
import 'package:customer/l10n/app_localizations.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Resolves a service type to its display name (server name first, then the localized default).
String tripServiceName(AppLocalizations l10n, List services, String type) {
  for (final s in services) {
    if (s.type == type && s.name.isNotEmpty) return s.name as String;
  }
  return switch (type) {
    'bike' => l10n.vehicleBike,
    'auto' => l10n.vehicleAuto,
    'parcel' => l10n.vehicleParcel,
    'logistics' => l10n.vehicleLogistics,
    _ => type,
  };
}

/// Trip details: route map, who drove, receipt, pickup → drop timeline and post-ride actions.
/// [trip] is a ride map from the history list; when opened by link it is fetched by [rideId].
class TripDetailsPage extends ConsumerStatefulWidget {
  const TripDetailsPage({super.key, this.trip, this.rideId});
  final Map<String, dynamic>? trip;
  final String? rideId;

  @override
  ConsumerState<TripDetailsPage> createState() => _TripDetailsPageState();
}

class _TripDetailsPageState extends ConsumerState<TripDetailsPage> {
  Map<String, dynamic>? _trip;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _trip = widget.trip;
    if (_trip == null) _load();
  }

  Future<void> _load() async {
    final id = widget.rideId;
    if (id == null) {
      setState(() => _error = 'missing');
      return;
    }
    setState(() => _error = null);
    try {
      final t = await ref.read(rideRepositoryProvider).get(id);
      if (mounted) setState(() => _trip = t);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final trip = _trip;

    Widget body;
    if (trip == null) {
      body = _error == null
          ? const ShimmerLoader(lines: 6)
          : ErrorState(message: l10n.tripLoadFailed, onRetry: _load);
    } else {
      body = _TripBody(
        trip: trip,
        onRated: (n) {
          setState(() => _trip = {...trip, 'riderRating': n});
          ref.invalidate(rideHistoryProvider);
        },
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: c.bgPrimary,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, PrilaSpace.lg, 0),
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/home'),
                  icon: Icon(
                    LucideIcons.arrowLeft,
                    size: 24,
                    color: c.textPrimary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PrilaSpace.lg,
                  0,
                  PrilaSpace.lg,
                  PrilaSpace.md,
                ),
                child: Text(l10n.tripDetails, style: text.headlineMedium),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripBody extends ConsumerWidget {
  const _TripBody({required this.trip, required this.onRated});
  final Map<String, dynamic> trip;
  final ValueChanged<int> onRated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final services =
        ref.watch(bootstrapProvider).valueOrNull?.services ?? const [];

    final status = trip['status']?.toString() ?? '';
    final cancelled = isCancelledStatus(status);
    final completed = isCompletedStatus(status);
    final type = trip['serviceType']?.toString() ?? '';
    final service = tripServiceName(l10n, services, type);
    final driver = tripDriverName(trip);
    final title = driver == null ? service : l10n.tripWith(service, driver);
    final created = tripCreatedAt(trip);
    final pickupAt = tripPickupAt(trip);
    final dropAt = tripDropAt(trip);
    final pickup = trip['pickup'] is Map ? trip['pickup'] as Map : const {};
    final drop = trip['drop'] is Map ? trip['drop'] as Map : const {};
    String time(DateTime? d) =>
        d == null ? '' : DateFormat('h:mm a', locale).format(d);
    String where(Map m) {
      final v = fullPlace(m);
      return v.isNotEmpty ? v : '—';
    }

    final rating = tripRating(trip);

    // Cancelled trips: who cancelled, why, and (only when the server reports it) whether a fee was charged.
    final cancelCode = trip['cancelReasonCode']?.toString();
    final cancelReason = CancelReason.values
        .where((r) => r.code == cancelCode)
        .firstOrNull;
    final charged = (trip['cancellationFeePaise'] as num?)?.toInt();
    final cancelLines = <String>[
      if (cancelled)
        switch (status) {
          'cancelled_by_rider' => l10n.cancelledByYou,
          'cancelled_by_pilot' => l10n.cancelledByPilot,
          _ => l10n.cancelledByPrila,
        },
      if (cancelled && cancelReason != null)
        l10n.cancelledReasonLine(cancelReason.label(l10n)),
      if (cancelled && charged != null)
        charged > 0
            ? l10n.cancelledFeeCharged(inr2(charged))
            : l10n.cancelledNoFee,
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        PrilaSpace.lg,
        0,
        PrilaSpace.lg,
        PrilaSpace.xxxl + MediaQuery.paddingOf(context).bottom,
      ),
      child: PrilaMaxWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RoutePreview(trip: trip),
            const SizedBox(height: PrilaSpace.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.headlineSmall),
                      if (created != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          DateFormat('d MMM • h:mm a', locale).format(created),
                          style: text.bodyMedium?.copyWith(color: c.textMuted),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            inr2(paidPaise(trip)),
                            style: text.titleMedium?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                              fontFeatures: _tabular,
                            ),
                          ),
                          if (cancelled) ...[
                            const SizedBox(width: PrilaSpace.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: c.dropRedSoft,
                                borderRadius: BorderRadius.circular(
                                  PrilaRadius.pill,
                                ),
                              ),
                              child: Text(
                                l10n.statusCancelled,
                                style: text.labelSmall?.copyWith(
                                  color: c.dropRed,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      for (final line in cancelLines) ...[
                        const SizedBox(height: 4),
                        Text(
                          line,
                          style: text.bodyMedium?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: PrilaSpace.md),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: c.brandAccentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(LucideIcons.user, size: 24, color: c.brandAccent),
                ),
              ],
            ),
            const SizedBox(height: PrilaSpace.lg),
            // No receipt or invoice for a ride that never happened.
            if (!cancelled) ...[
              Wrap(
                spacing: PrilaSpace.md,
                runSpacing: PrilaSpace.sm,
                children: [
                  _PillButton(
                    icon: LucideIcons.receiptText,
                    label: l10n.receipt,
                    onTap: () => _showReceipt(context, trip),
                  ),
                  _PillButton(
                    icon: LucideIcons.fileText,
                    label: l10n.invoice,
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.invoiceSoon)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
            _TimelineRow(
              dot: TripDot(color: c.pickupGreen),
              address: where(pickup),
              time: cancelled ? '' : time(pickupAt),
              connector: true,
            ),
            _TimelineRow(
              dot: TripDot(color: c.dropRed, square: true),
              address: where(drop),
              time: cancelled ? '' : time(dropAt),
              connector: false,
            ),
            const SizedBox(height: 20),
            Divider(height: 1, indent: 44, color: c.borderNav),
            if (completed) ...[
              _ActionRow(
                icon: LucideIcons.handCoins,
                title: l10n.noTip,
                action: l10n.addTip,
                onAction: () =>
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l10n.tipSoon))),
              ),
              Divider(height: 1, indent: 44, color: c.borderNav),
              _ActionRow(
                icon: LucideIcons.star,
                iconColor: rating != null ? c.ratingAmber : null,
                title: rating != null ? l10n.ratedStars(rating) : l10n.noRating,
                action: rating != null ? null : l10n.rateRide,
                onAction: () => _showRateSheet(context, ref, trip, onRated),
              ),
              Divider(height: 1, indent: 44, color: c.borderNav),
            ],
            _ActionRow(
              icon: LucideIcons.circleHelp,
              title: l10n.getHelpRide,
              subtitle: l10n.getHelpRideSub,
              onTap: () {
                final id = (trip['id'] ?? trip['_id'])?.toString();
                HelpRouter.open(context, id == null || id.isEmpty ? const HelpContext.general() : HelpContext.ride(id));
              },
            ),
            Divider(height: 1, indent: 44, color: c.borderNav),
          ],
        ),
      ),
    );
  }
}

/// 170px rounded, non-interactive route map (camera fitted to the route, 40px padding).
/// Without coordinates it shows the route summary instead of an empty box.
class _RoutePreview extends ConsumerWidget {
  const _RoutePreview({required this.trip});
  final Map<String, dynamic> trip;

  static LatLng? _pt(Object? geo) {
    final co = (geo as Map?)?['coordinates'];
    if (co is List && co.length >= 2 && co[0] is num && co[1] is num) {
      return LatLng((co[1] as num).toDouble(), (co[0] as num).toDouble());
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.prilaColors;
    final pickupPlace = placeFromRide(trip['pickup']);
    final dropPlace = placeFromRide(trip['drop']);
    final pickup = pickupPlace != null
        ? LatLng(pickupPlace.lat, pickupPlace.lng)
        : _pt((trip['pickup'] as Map?)?['location']);
    final drop = dropPlace != null
        ? LatLng(dropPlace.lat, dropPlace.lng)
        : _pt((trip['drop'] as Map?)?['location']);

    final enc = trip['routePolyline'];
    var route = enc is String && enc.isNotEmpty
        ? Geo.decodePolyline(enc)
        : const <LatLng>[];
    if (route.length < 2) route = [?pickup, ?drop];

    final radius = BorderRadius.circular(18);
    if (route.length < 2) {
      return _MapPlaceholder(
        from: shortPlace(trip['pickup']),
        to: shortPlace(trip['drop']),
      );
    }

    final icons = ref
        .watch(
          mapMarkerIconsProvider(
            MarkerPalette(
              dpr: MediaQuery.devicePixelRatioOf(context),
              pickup: c.pickupGreen,
              drop: c.dropRed,
              pilot: c.brandAccent,
            ),
          ),
        )
        .valueOrNull;
    final bounds = Geo.bounds(route);
    final center = LatLng(
      (bounds.northeast.latitude + bounds.southwest.latitude) / 2,
      (bounds.northeast.longitude + bounds.southwest.longitude) / 2,
    );

    return SizedBox(
      height: 170,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: radius,
              child: IgnorePointer(
                child: PrilaMap(
                  initialTarget: center,
                  initialZoom: Geo.fitZoom(bounds),
                  gesturesEnabled: false,
                  markers: {
                    if (pickup != null && icons != null)
                      Marker(
                        markerId: const MarkerId('pickup'),
                        position: pickup,
                        icon: icons.pickup,
                        anchor: const Offset(0.5, 1),
                      ),
                    if (drop != null && icons != null)
                      Marker(
                        markerId: const MarkerId('drop'),
                        position: drop,
                        icon: icons.drop,
                        anchor: const Offset(0.5, 1),
                      ),
                  },
                  polylines: {
                    Polyline(
                      polylineId: const PolylineId('route'),
                      points: route,
                      color: c.brandDark,
                      width: 4,
                      jointType: JointType.round,
                      startCap: Cap.roundCap,
                      endCap: Cap.roundCap,
                    ),
                  },
                  onMapCreated: (ctrl) async {
                    try {
                      await ctrl.moveCamera(
                        CameraUpdate.newLatLngBounds(bounds, 40),
                      );
                    } catch (_) {
                      // not laid out yet: centre + zoom is still a fair preview
                    }
                  },
                ),
              ),
            ),
          ),
          // 1px border drawn above the map so the clipped corners stay crisp.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: c.borderNav),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: c.bgSecondary,
        shape: StadiumBorder(side: BorderSide(color: c.borderDefault)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 42,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: c.textPrimary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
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

/// One stop of the timeline. The pickup row draws the dashed connector down to the drop row.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.dot,
    required this.address,
    required this.time,
    required this.connector,
  });
  final Widget dot;
  final String address;
  final String time;
  final bool connector;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 14,
            child: Column(
              children: [
                const SizedBox(height: 5),
                dot,
                if (connector)
                  Expanded(
                    child: CustomPaint(
                      painter: _DashPainter(c.borderStrong),
                      size: const Size(2, double.infinity),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: PrilaSpace.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: connector ? 20 : 0),
              child: Text(
                address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge,
              ),
            ),
          ),
          if (time.isNotEmpty) ...[
            const SizedBox(width: PrilaSpace.md),
            Text(time, style: text.bodyMedium?.copyWith(color: c.textMuted)),
          ],
        ],
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final x = size.width / 2;
    for (double y = 4; y < size.height - 2; y += 6) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + 3).clamp(0, size.height - 2)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
    this.onTap,
    this.iconColor,
  });
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;

  /// Trailing violet link text; when null and [onTap] is set a chevron is shown instead.
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final tap = onTap ?? (action != null ? onAction : null);
    return InkWell(
      onTap: tap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor ?? c.textSecondary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall),
                    if (subtitle != null)
                      Text(subtitle!, style: text.bodySmall),
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(width: PrilaSpace.md),
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                    ),
                    child: Text(
                      action!,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.brandAccent,
                      ),
                    ),
                  ),
                ),
              ] else if (onTap != null)
                Icon(LucideIcons.chevronRight, size: 20, color: c.textPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sheets ──────────────────────────────────────────────────────────────

Future<void> _sheet(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.lg,
            0,
            PrilaSpace.lg,
            PrilaSpace.xl,
          ),
          child: builder(ctx),
        ),
      ),
    );

Future<void> _showReceipt(BuildContext context, Map<String, dynamic> trip) {
  final l10n = AppLocalizations.of(context);
  final lines = fareLines(trip['fare']);
  String label(FareLineKind k) => fareLineLabel(l10n, k);
  final method = trip['paymentMethod']?.toString() == 'upi'
      ? l10n.payUpi
      : l10n.cash;
  return _sheet(context, (ctx) {
    final c = ctx.prilaColors;
    final text = Theme.of(ctx).textTheme;
    Widget row(String k, String v, {bool strong = false, Color? color}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  k,
                  style: (strong ? text.titleSmall : text.bodyMedium)?.copyWith(
                    color: strong ? c.textPrimary : c.textSecondary,
                  ),
                ),
              ),
              Text(
                v,
                style: (strong ? text.titleMedium : text.bodyMedium)?.copyWith(
                  fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? c.textPrimary,
                  fontFeatures: _tabular,
                ),
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.fareBreakdown, style: text.titleLarge),
        const SizedBox(height: PrilaSpace.sm),
        for (final l in lines)
          l.kind == FareLineKind.discount
              ? row(label(l.kind), '− ${inr2(l.paise)}', color: c.pickupGreen)
              : row(label(l.kind), inr2(l.paise)),
        Divider(height: 24, color: c.borderNav),
        row(l10n.totalPaid, inr2(paidPaise(trip)), strong: true),
        row(l10n.paymentMethodLabel, method),
      ],
    );
  });
}

Future<void> _showRateSheet(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> trip,
  ValueChanged<int> onRated,
) {
  final id = trip['id']?.toString();
  final messenger = ScaffoldMessenger.of(context);
  return _sheet(
    context,
    (_) => _RateSheet(
      onSubmit: (n) async {
        if (id == null) return false;
        try {
          await ref.read(rideRepositoryProvider).rate(id, n, const []);
          onRated(n);
          return true;
        } catch (e) {
          messenger.showSnackBar(
            SnackBar(content: Text(e is AppFailure ? e.message : e.toString())),
          );
          return false;
        }
      },
    ),
  );
}

class _RateSheet extends StatefulWidget {
  const _RateSheet({required this.onSubmit});
  final Future<bool> Function(int rating) onSubmit;

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  var _rating = 5;
  var _busy = false;

  Future<void> _submit() async {
    setState(() => _busy = true);
    final ok = await widget.onSubmit(_rating);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.howWasRide, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: PrilaSpace.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var n = 1; n <= 5; n++)
              IconButton(
                onPressed: () => setState(() => _rating = n),
                constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
                icon: Icon(
                  LucideIcons.star,
                  size: 36,
                  color: n <= _rating ? c.ratingAmber : c.borderStrong,
                ),
              ),
          ],
        ),
        const SizedBox(height: PrilaSpace.md),
        PrilaButton(
          label: l10n.submitRating,
          onPressed: _submit,
          loading: _busy,
        ),
      ],
    );
  }
}

/// Shown when a trip has no usable coordinates: pickup → drop in words, never a blank rectangle.
class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.from, required this.to});
  final String from;
  final String to;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    Widget stop(Widget dot, String label) => Row(
      children: [
        dot,
        const SizedBox(width: PrilaSpace.md),
        Expanded(
          child: Text(
            label.isEmpty ? '—' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: c.textPrimary,
            ),
          ),
        ),
      ],
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 170),
      width: double.infinity,
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.borderNav),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.mapPinOff, size: 18, color: c.textMuted),
              const SizedBox(width: PrilaSpace.sm),
              Expanded(
                child: Text(
                  l10n.mapUnavailable,
                  style: text.bodySmall?.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: PrilaSpace.lg),
          stop(TripDot(color: c.pickupGreen), from),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
            child: Container(width: 2, height: 14, color: c.borderStrong),
          ),
          stop(TripDot(color: c.dropRed, square: true), to),
        ],
      ),
    );
  }
}
