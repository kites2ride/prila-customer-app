import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/rides/presentation/trip_details_page.dart'
    show tripServiceName;
import 'package:customer/l10n/app_localizations.dart';

final rideHistoryProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
      return ref.watch(rideRepositoryProvider).history();
    });

enum _RideFilter { all, completed, cancelled }

bool _isCompleted(String s) => isCompletedStatus(s);
bool _isCancelled(String s) => isCancelledStatus(s);

/// Reads a place from a ride: `{name, address, lat, lng}` or `{name, address, location: {coordinates: [lng, lat]}}`.
PlacePoint? placeFromRide(Object? raw) {
  if (raw is! Map) return null;
  double? lat = (raw['lat'] as num?)?.toDouble();
  double? lng = (raw['lng'] as num?)?.toDouble();
  final coords = (raw['location'] as Map?)?['coordinates'];
  if ((lat == null || lng == null) && coords is List && coords.length >= 2) {
    lng = (coords[0] as num?)?.toDouble();
    lat = (coords[1] as num?)?.toDouble();
  }
  if (lat == null || lng == null) return null;
  final address = stripPlusCode(raw['address']?.toString() ?? '');
  final name = stripPlusCode(raw['name']?.toString() ?? '');
  return PlacePoint(
    name: name.isNotEmpty ? name : address,
    address: address,
    lat: lat,
    lng: lng,
  );
}

/// Quick-books the same trip again: the old drop becomes the destination, the old pickup the pickup.
void rebookTrip(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> r,
  String serviceName,
) {
  final pickup = placeFromRide(r['pickup']);
  final drop = placeFromRide(r['drop']);
  if (pickup == null || drop == null) return;
  final draft = ref.read(bookingDraftProvider.notifier);
  draft.start(
    serviceType: r['serviceType']?.toString() ?? 'bike',
    serviceName: serviceName,
    drop: drop,
  );
  draft.setPoint(TripEnd.pickup, pickup);
  context.push('/book');
}

const _tabular = [FontFeature.tabularFigures()];

class RideHistoryTab extends ConsumerStatefulWidget {
  const RideHistoryTab({super.key});

  @override
  ConsumerState<RideHistoryTab> createState() => _RideHistoryTabState();
}

class _RideHistoryTabState extends ConsumerState<RideHistoryTab> {
  var _filter = _RideFilter.all;

  List<Map<String, dynamic>> _filtered(
    List<Map<String, dynamic>> items,
  ) => switch (_filter) {
    _RideFilter.all => items,
    _RideFilter.completed =>
      items.where((r) => _isCompleted(r['status']?.toString() ?? '')).toList(),
    _RideFilter.cancelled =>
      items.where((r) => _isCancelled(r['status']?.toString() ?? '')).toList(),
  };

  Future<void> _refresh() async {
    try {
      ref.invalidate(rideHistoryProvider);
      await ref.read(rideHistoryProvider.future);
    } catch (_) {}
  }

  /// Empty / error states stay centred but can still be pulled to refresh.
  Widget _pullable(Widget child) => RefreshIndicator(
    color: Theme.of(context).colorScheme.primary,
    onRefresh: _refresh,
    child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: child,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final async = ref.watch(rideHistoryProvider);
    final services =
        ref.watch(bootstrapProvider).valueOrNull?.services ?? const [];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                PrilaSpace.lg,
                PrilaSpace.lg,
                PrilaSpace.lg,
                PrilaSpace.md,
              ),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.borderNav)),
              ),
              child: Text(l10n.ridesTab, style: text.headlineMedium),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
              child: Row(
                children: [
                  for (final f in _RideFilter.values) ...[
                    _FilterChip(
                      label: switch (f) {
                        _RideFilter.all => l10n.filterAll,
                        _RideFilter.completed => l10n.filterCompleted,
                        _RideFilter.cancelled => l10n.filterCancelled,
                      },
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                    const SizedBox(width: PrilaSpace.sm),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: async.when(
                loading: () => const TripListSkeleton(),
                error: (e, _) => _pullable(
                  ErrorState(
                    message: e.toString(),
                    onRetry: () => ref.invalidate(rideHistoryProvider),
                  ),
                ),
                data: (all) {
                  final items = _filtered(all);
                  if (items.isEmpty)
                    return _pullable(EmptyState(message: l10n.noRidesYet));
                  return RefreshIndicator(
                    color: Theme.of(context).colorScheme.primary,
                    onRefresh: _refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(bottom: context.navBottomSpace),
                      itemCount: items.length,
                      // Inset past the vehicle tile so the line starts under the text.
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        thickness: 1,
                        indent: PrilaSpace.lg + 52 + 14,
                        endIndent: PrilaSpace.lg,
                        color: c.borderDefault,
                      ),
                      itemBuilder: (context, i) {
                        final r = items[i];
                        return TripRow(
                          trip: r,
                          serviceName: tripServiceName(
                            l10n,
                            services,
                            r['serviceType']?.toString() ?? '',
                          ),
                          onRebook: () => rebookTrip(
                            context,
                            ref,
                            r,
                            tripServiceName(
                              l10n,
                              services,
                              r['serviceType']?.toString() ?? '',
                            ),
                          ),
                        ).prilaEnter(context, index: i);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One compact, scannable trip: vehicle tile · destination · date & time · fare/status · Rebook.
class TripRow extends StatelessWidget {
  const TripRow({
    super.key,
    required this.trip,
    required this.serviceName,
    required this.onRebook,
  });
  final Map<String, dynamic> trip;
  final String serviceName;
  final VoidCallback onRebook;

  String _statusText(AppLocalizations l10n, String s) => switch (s) {
    'requested' || 'searching' => l10n.statusSearching,
    'pilot_assigned' || 'pilot_arriving' => l10n.statusPilotComing,
    'pilot_arrived' => l10n.statusPilotArrived,
    'in_progress' => l10n.statusInProgress,
    _ => s.replaceAll('_', ' '),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final id = trip['id']?.toString() ?? '';
    final type = trip['serviceType']?.toString() ?? '';
    final status = trip['status']?.toString() ?? '';
    final cancelled = isCancelledStatus(status);
    final completed = isCompletedStatus(status);
    final dropName = shortPlace(trip['drop']);
    final pickupName = shortPlace(trip['pickup']);
    // "Pickup → Drop" so two trips to the same place can be told apart; just the drop when pickup is unknown.
    final routeTitle = pickupName.isNotEmpty && dropName.isNotEmpty
        ? '$pickupName → $dropName'
        : (dropName.isNotEmpty ? dropName : serviceName);
    final created = tripCreatedAt(trip);
    final canRebook =
        placeFromRide(trip['pickup']) != null &&
        placeFromRide(trip['drop']) != null;

    final fareStyle = text.bodyMedium?.copyWith(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      color: c.textSecondary,
      fontFeatures: _tabular,
    );
    final Widget third = completed
        ? Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${inr2(paidPaise(trip))} • ',
                  style: fareStyle?.copyWith(color: c.textMuted),
                ),
                TextSpan(
                  text: l10n.filterCompleted,
                  style: fareStyle?.copyWith(color: c.pickupGreen),
                ),
              ],
            ),
          )
        : cancelled
        ? Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${inr2(0)} • ',
                  style: fareStyle?.copyWith(color: c.textMuted),
                ),
                TextSpan(
                  text: l10n.statusCancelled,
                  style: fareStyle?.copyWith(color: c.dropRed),
                ),
              ],
            ),
          )
        : Text(
            _statusText(l10n, status),
            style: fareStyle?.copyWith(color: c.brandAccent),
          );

    return InkWell(
      // Finished trips open their details; a trip still in progress goes back to live tracking.
      onTap: id.isEmpty
          ? null
          : () => (completed || cancelled)
                ? context.push('/trip/$id', extra: trip)
                : context.push('/ride/$id'),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: PrilaSpace.lg,
          vertical: 14,
        ),
        child: Row(
          children: [
            PrilaVehicleIcon.fromString(type, boxSize: 52, iconSize: 34),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    routeTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (created != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('d MMM • HH:mm', locale).format(created),
                      style: text.bodyMedium?.copyWith(color: c.textMuted),
                    ),
                  ],
                  const SizedBox(height: 2),
                  third,
                  // Secondary action, under the details (so it never squeezes the route), completed trips only:
                  // rebooking a trip that never happened is not a useful shortcut.
                  if (canRebook && completed) ...[
                    const SizedBox(height: PrilaSpace.sm),
                    _RebookPill(label: l10n.rebook, onTap: onRebook),
                  ],
                ],
              ),
            ),
            const SizedBox(width: PrilaSpace.sm),
            // Whole row opens the trip: say so.
            Icon(LucideIcons.chevronRight, size: 20, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

class _RebookPill extends StatelessWidget {
  const _RebookPill({required this.label, required this.onTap});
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
            height: 34,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.refreshCw, size: 14, color: c.textPrimary),
                  const SizedBox(width: 6),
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

/// Filter pill: active = solid dark fill, inactive = white with a hairline border.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? c.brandDark : c.bgPrimary,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.brandDark : c.borderDefault),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 34, maxHeight: 34),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected ? c.textOnDark : c.textSecondary,
                    fontWeight: FontWeight.w600,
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
