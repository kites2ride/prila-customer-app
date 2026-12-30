import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/services/location_accuracy_service.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/location_pair_tile.dart';
import 'package:customer/core/widgets/out_of_service_state.dart';
import 'package:customer/features/rides/data/nearby_pilots_repository.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/places/domain/place_display.dart';
import 'package:customer/features/places/domain/place_query.dart';
import 'package:customer/l10n/app_localizations.dart';
import 'package:customer/core/widgets/location_status_banner.dart';

/// set_route: choose pickup + drop. Free sources first (current location, saved,
/// recents, ops landmarks); Google only when typing and local results are thin.
class SearchPlacePage extends ConsumerStatefulWidget {
  const SearchPlacePage({super.key, this.focus = TripEnd.drop});
  final TripEnd focus;

  @override
  ConsumerState<SearchPlacePage> createState() => _SearchPlacePageState();
}

enum _SearchIssue { none, offline, unavailable }

class _SearchPlacePageState extends ConsumerState<SearchPlacePage> {
  final _pickupCtrl = TextEditingController();
  final _dropCtrl = TextEditingController();
  final _pickupFocus = FocusNode();
  final _dropFocus = FocusNode();

  late TripEnd _active = widget.focus;
  String _sessionToken = PlacesRepository.newSessionToken();
  Timer? _debounce;
  CancelToken? _inflight;
  var _seq = 0; // monotonic request id: only the newest search may update the UI
  String? _lastQuery; // last trimmed text acted on

  List<PlaceSuggestion> _results = const [];
  var _searching = false;
  var _issue = _SearchIssue.none;
  int? _resolving; // index of the row being resolved (Place Details)

  LocationResult? _location;
  var _locating = false;
  var _advanced = false;
  var _checking = false; // pre-navigation /rides/estimate in flight
  String? _blockedMsg; // server's out-of-area message for the chosen drop

  @override
  void initState() {
    super.initState();
    final draft = ref.read(bookingDraftProvider);
    _pickupFocus.addListener(() => _onFocus(TripEnd.pickup, _pickupFocus));
    _dropFocus.addListener(() => _onFocus(TripEnd.drop, _dropFocus));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Localizations can't be read in initState — fill the fields on the first frame.
      if (!mounted) return;
      _syncFields(draft);
      (_active == TripEnd.pickup ? _pickupFocus : _dropFocus).requestFocus();
      if (draft.pickup == null || draft.pickupIsCurrentLocation)
        _useCurrentLocation();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _inflight?.cancel();
    _pickupCtrl.dispose();
    _dropCtrl.dispose();
    _pickupFocus.dispose();
    _dropFocus.dispose();
    super.dispose();
  }

  // ---------- helpers
  TextEditingController get _ctrl =>
      _active == TripEnd.pickup ? _pickupCtrl : _dropCtrl;

  void _syncFields(BookingDraft d) {
    final l10n = _l10nOrNull;
    _pickupCtrl.text = d.pickupIsCurrentLocation
        ? (l10n?.currentLocation ?? d.pickup?.name ?? '')
        : (d.pickup?.name ?? '');
    _dropCtrl.text = d.drop?.name ?? '';
  }

  bool get _isResumed =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  AppLocalizations? get _l10nOrNull =>
      mounted ? AppLocalizations.of(context) : null;

  void _onFocus(TripEnd end, FocusNode node) {
    if (!node.hasFocus) return;
    if (end == _active && _lastQuery != null) return; // same field regained focus: keep results
    _lastQuery = null;
    _seq++;
    _debounce?.cancel();
    setState(() {
      _searching = false;
      _active = end;
      _results = const [];
      _issue = _SearchIssue.none;
    });
    final c = end == TripEnd.pickup ? _pickupCtrl : _dropCtrl;
    // Select all so typing replaces the chosen place (Uber/Rapido behaviour).
    c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
  }

  // ---------- current location
  /// Asks for permission when needed (the permissions screen already explained why).
  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final loc = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    setState(() {
      _location = loc;
      _locating = false;
    });
    if (loc is! LocationOk) return;
    final l10n = AppLocalizations.of(context);
    String? address;
    try {
      address = await ref
          .read(placesRepositoryProvider)
          .reverse(loc.position.latitude, loc.position.longitude);
    } catch (_) {
      address = null; // still usable: we have coordinates
    }
    if (!mounted) return;
    ref
        .read(bookingDraftProvider.notifier)
        .setPoint(
          TripEnd.pickup,
          PlacePoint(
            name: (address ?? '').trim().isNotEmpty
                ? address!.split(',').first.trim()
                : l10n.currentLocation,
            address: address ?? '',
            lat: loc.position.latitude,
            lng: loc.position.longitude,
          ),
          isCurrentLocation: true,
        );
    _pickupCtrl.text = l10n.currentLocation;
    if (_active == TripEnd.pickup) _dropFocus.requestFocus();
    // Rider opened search with a drop already chosen (saved / recent on home).
    _maybeAdvance();
  }

  // ---------- typing
  void _onChanged(String text) {
    final q = text.trim();
    // Same text again (cursor move, focus, parent rebuild): nothing to redo, nothing to clear.
    if (q == _lastQuery) return;
    _lastQuery = q;
    _debounce?.cancel();
    final cfg = ref.read(bootstrapProvider).valueOrNull;
    final minChars = cfg?.searchMinChars ?? 3;
    _seq++; // an answer for the older text must not land on the newer one
    if (q.length < minChars) {
      _inflight?.cancel();
      setState(() {
        _results = const [];
        _searching = false;
        _issue = _SearchIssue.none;
      });
      return;
    }
    _debounce = Timer(
      Duration(milliseconds: cfg?.searchDebounceMs ?? 300),
      () => _search(q),
    );
    setState(() => _searching = true); // keep old rows, show the progress bar
  }

  Future<void> _search(String q) async {
    _inflight?.cancel();
    final token = CancelToken();
    _inflight = token;
    final seq = ++_seq;
    // Previous results stay on screen while this loads (the progress bar shows activity).
    setState(() {
      _searching = true;
      _issue = _SearchIssue.none;
    });
    final near = ref.read(bookingDraftProvider).pickup ?? _locationPoint;
    final repo = ref.read(placesRepositoryProvider);
    Future<List<PlaceSuggestion>> fetch(String query) => repo.autocomplete(
      query: query,
      sessionToken: _sessionToken,
      lat: near?.lat,
      lng: near?.lng,
      cancelToken: token,
    );
    try {
      final normalized = PlaceQuery.normalize(q);
      var r = await fetch(normalized);
      if (!mounted || seq != _seq) return; // stale response
      if (r.isEmpty) {
        // Long address with no hit: retry once with its primary landmark.
        final short = PlaceQuery.fallback(q);
        if (short != null && short != normalized) {
          r = await fetch(short);
          if (!mounted || seq != _seq) return;
        }
      }
      setState(() {
        _results = r;
        _searching = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq || token.isCancelled) return;
      setState(() {
        _searching = false;
        _results = const [];
        _issue = e is NetworkFailure
            ? _SearchIssue.offline
            : _SearchIssue.unavailable;
      });
    }
  }

  PlacePoint? get _locationPoint {
    final l = _location;
    return l is LocationOk
        ? PlacePoint(
            name: '',
            address: '',
            lat: l.position.latitude,
            lng: l.position.longitude,
          )
        : null;
  }

  // ---------- choosing
  Future<void> _choose(PlacePoint p) async {
    ref.read(bookingDraftProvider.notifier).setPoint(_active, p);
    (_active == TripEnd.pickup ? _pickupCtrl : _dropCtrl).text = p.name;
    _lastQuery = null;
    _debounce?.cancel();
    _seq++;
    setState(() {
      _searching = false;
      _results = const [];
      _issue = _SearchIssue.none;
      _blockedMsg = null;
    });
    _sessionToken =
        PlacesRepository.newSessionToken(); // session ends on selection
    final d = ref.read(bookingDraftProvider);
    if (_active == TripEnd.pickup && d.drop == null) {
      _dropFocus.requestFocus();
      return;
    }
    if (_active == TripEnd.drop && d.pickup == null) {
      _pickupFocus.requestFocus();
      return;
    }
    _advanced = false;
    _maybeAdvance();
  }

  Future<void> _chooseSuggestion(int index, PlaceSuggestion s) async {
    final resolved = s.resolved;
    if (resolved != null) return _choose(resolved);
    if (s.placeId == null || _resolving != null) return;
    setState(() => _resolving = index);
    try {
      final p = await ref
          .read(placesRepositoryProvider)
          .place(
            placeId: s.placeId!,
            name: s.mainText,
            sessionToken: _sessionToken,
          );
      if (!mounted) return;
      setState(() => _resolving = null);
      await _choose(
        PlacePoint(
          name: s.mainText,
          address: p.address,
          lat: p.lat,
          lng: p.lng,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _resolving = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is AppFailure
                ? e.message
                : AppLocalizations.of(context).errorGeneric,
          ),
        ),
      );
    }
  }

  Future<void> _maybeAdvance() async {
    final d = ref.read(bookingDraftProvider);
    if (!d.routeReady || _advanced || !mounted) return;
    _advanced = true; // also blocks double-taps while the check runs
    FocusScope.of(context).unfocus();
    setState(() {
      _checking = true;
      _blockedMsg = null;
    });
    Map<String, dynamic>? estimate;
    try {
      estimate = await ref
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
            shakthi: ref.read(shaktiRequestProvider),
          );
    } catch (e) {
      if (e is AppFailure && e.code == OutOfServiceState.code) {
        if (!mounted) return;
        setState(() {
          _checking = false;
          _blockedMsg = e.message;
        });
        _advanced = false;
        return; // stay here so the rider can pick another drop
      }
      // Any other failure: let the confirm screen fetch and show its own retry.
    }
    if (!mounted) return;
    setState(() => _checking = false);
    context.push('/book/confirm', extra: estimate).then((_) {
      if (!mounted) return;
      _advanced = false;
      _syncFields(ref.read(bookingDraftProvider));
    });
  }

  Future<void> _openMap({SavedLabel? saveAs}) async {
    FocusScope.of(context).unfocus();
    final end = _active;
    final ok = await context.push<bool>('/book/map?end=${end.name}');
    if (ok != true || !mounted) return;
    final d = ref.read(bookingDraftProvider);
    if (saveAs != null) {
      final picked = end == TripEnd.pickup ? d.pickup : d.drop;
      if (picked != null) _saveLabel(saveAs, picked);
    }
    _syncFields(d);
    if (_active == TripEnd.pickup && d.drop == null) {
      _dropFocus.requestFocus();
    } else {
      _advanced = false;
      _maybeAdvance();
    }
  }

  Future<void> _saveAs(PlacePoint p) async {
    final l10n = AppLocalizations.of(context);
    final label = await showModalBottomSheet<SavedLabel>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.house),
              title: Text(l10n.saveAsHome),
              onTap: () => Navigator.pop(ctx, SavedLabel.home),
            ),
            ListTile(
              leading: const Icon(LucideIcons.briefcase),
              title: Text(l10n.saveAsWork),
              onTap: () => Navigator.pop(ctx, SavedLabel.work),
            ),
          ],
        ),
      ),
    );
    if (label == null || !mounted) return;
    await _saveLabel(label, p);
  }

  Future<void> _saveLabel(SavedLabel label, PlacePoint p) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(placesRepositoryProvider).save(label, p);
      ref.invalidate(myPlacesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.savedPlaceDone)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is AppFailure ? e.message : l10n.errorGeneric),
          ),
        );
      }
    }
  }

  // ---------- UI
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final draft = ref.watch(bookingDraftProvider);
    final mine = ref.watch(myPlacesProvider).valueOrNull ?? const MyPlaces();
    final q = _ctrl.text.trim();
    final typing =
        q.isNotEmpty &&
        !(_active == TripEnd.pickup &&
            draft.pickupIsCurrentLocation &&
            q == l10n.currentLocation) &&
        q !=
            (_active == TripEnd.pickup ? draft.pickup?.name : draft.drop?.name);

    final locals = <PlacePoint>[
      for (final s in mine.saved) s.place,
      for (final r in mine.recents)
        if (!mine.saved.any((s) => s.place.sameSpot(r))) r,
    ];
    final ql = q.toLowerCase();
    final localMatches = typing
        ? locals
              .where(
                (p) =>
                    p.name.toLowerCase().contains(ql) ||
                    p.address.toLowerCase().contains(ql),
              )
              .take(3)
              .toList()
        : const <PlacePoint>[];
    final recentsShown = [
      for (final r in mine.recents)
        if (!mine.saved.any((s) => s.place.sameSpot(r))) r,
    ];
    final hasGoogle = _results.any((r) => r.source == SuggestionSource.google);

    return Scaffold(
      appBar: AppBar(
        // With a back arrow the pill follows it; as a root page it keeps the 16dp page margin (never x = 0).
        titleSpacing: Navigator.of(context).canPop() ? 0 : PrilaSpace.lg,
        title: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _ServicePill(
            icon: serviceIcon(draft.serviceType),
            label: draft.serviceName,
            tint: colors.serviceTint(draft.serviceType),
          ),
        ),
      ),
      body: Column(
        children: [
          _RouteInputs(
            pickupCtrl: _pickupCtrl,
            dropCtrl: _dropCtrl,
            pickupFocus: _pickupFocus,
            dropFocus: _dropFocus,
            active: _active,
            onChanged: _onChanged,
            onSwap: draft.routeReady
                ? () {
                    ref.read(bookingDraftProvider.notifier).swap();
                    _syncFields(ref.read(bookingDraftProvider));
                    setState(() {});
                  }
                : null,
            onClear: () {
              _ctrl.clear();
              _onChanged('');
            },
          ),
          const LocationStatusBanner(
            margin: EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.sm),
          ),
          if (_searching || _checking)
            const LinearProgressIndicator(minHeight: 2)
          else
            const SizedBox(height: 2),
          if (_blockedMsg != null)
            Container(
              margin: const EdgeInsets.fromLTRB(
                PrilaSpace.lg,
                PrilaSpace.sm,
                PrilaSpace.lg,
                PrilaSpace.sm,
              ),
              padding: const EdgeInsets.all(PrilaSpace.md),
              decoration: BoxDecoration(
                color: colors.dropRedSoft,
                borderRadius: BorderRadius.circular(PrilaRadius.card),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.mapPinOff, color: colors.dropRed, size: 22),
                  const SizedBox(width: PrilaSpace.md),
                  Expanded(
                    child: Text(
                      _blockedMsg!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                if (_active == TripEnd.pickup || draft.pickup == null)
                  _locationRow(l10n),
                _QuickActions(
                  onMap: () => _openMap(),
                  home: mine.savedFor(SavedLabel.home),
                  work: mine.savedFor(SavedLabel.work),
                  onSaved: (label, saved) => saved != null
                      ? _choose(saved.place)
                      : _openMap(saveAs: label),
                ).prilaEnter(context),
                if (q.isEmpty) ...[
                  if (recentsShown.isNotEmpty) _SectionLabel(l10n.recentPlaces),
                  for (final (i, r) in recentsShown.indexed)
                    _PlaceRow(
                      index: i,
                      icon: LucideIcons.history,
                      title: r.name,
                      subtitle: r.address,
                      onTap: () => _choose(r),
                      onSave: () => _saveAs(r),
                      saveTooltip: l10n.saveAsHome,
                    ),
                ] else if (typing) ...[
                  for (final p in localMatches)
                    _PlaceRow(
                      icon: LucideIcons.history,
                      title: p.name,
                      subtitle: p.address,
                      onTap: () => _choose(p),
                    ),
                  for (var i = 0; i < _results.length; i++)
                    _PlaceRow(
                      index: i,
                      icon: _results[i].source == SuggestionSource.landmark
                          ? LucideIcons.star
                          : LucideIcons.mapPin,
                      title: _results[i].mainText,
                      subtitle: _results[i].secondaryText,
                      busy: _resolving == i,
                      onTap: () => _chooseSuggestion(i, _results[i]),
                    ),
                  if (_issue == _SearchIssue.offline)
                    _InlineNotice(
                      icon: LucideIcons.wifiOff,
                      text: l10n.noInternet,
                      action: l10n.retry,
                      onAction: () => _search(q),
                    )
                  else if (_issue == _SearchIssue.unavailable)
                    _InlineNotice(
                      icon: LucideIcons.map,
                      text: l10n.searchUnavailable,
                      action: l10n.setOnMap,
                      onAction: _openMap,
                    )
                  else if (!_searching &&
                      _results.isEmpty &&
                      localMatches.isEmpty &&
                      q.length >=
                          (ref
                                  .read(bootstrapProvider)
                                  .valueOrNull
                                  ?.searchMinChars ??
                              3) &&
                      _debounce?.isActive != true)
                    _InlineNotice(
                      icon: LucideIcons.searchX,
                      text: l10n.noPlacesFound,
                      action: l10n.setOnMap,
                      onAction: _openMap,
                    ),
                  if (hasGoogle)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Text(
                        l10n.poweredByGoogle,
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationRow(AppLocalizations l10n) {
    final loc = _location;
    if (_locating) {
      return _ActionRow(
        icon: LucideIcons.locate,
        title: l10n.currentLocation,
        busy: true,
        onTap: () {},
      );
    }
    final svc = ref.read(locationServiceProvider);
    return switch (loc) {
      LocationServiceOff() => _InlineNotice(
        icon: LucideIcons.locateOff,
        text: l10n.locationOffTitle,
        action: l10n.turnOnLocation,
        onAction: () async {
          if (!mounted || !_isResumed) return; // explicit tap, foreground only
          // Google's one-tap "Turn on Location Accuracy" dialog (settings screen as the fallback).
          final out = await ref.read(locationAccuracyServiceProvider).ensure();
          if (mounted && out == AccuracyOutcome.enabled) _useCurrentLocation();
        },
      ),
      LocationDeniedForever() => _InlineNotice(
        icon: LucideIcons.mapPinOff,
        text: l10n.locationNeeded,
        action: l10n.openSettings,
        onAction: () {
          if (mounted && _isResumed) svc.openAppSettings();
        },
      ),
      LocationDenied() => _InlineNotice(
        icon: LucideIcons.mapPinOff,
        text: l10n.locationNeeded,
        action: l10n.allowLocation,
        onAction: () => _useCurrentLocation(),
      ),
      _ => _ActionRow(
        icon: LucideIcons.locate,
        title: l10n.useCurrentLocation,
        onTap: () {
          _active = TripEnd.pickup;
          _useCurrentLocation();
        },
      ),
    };
  }
}

// ---------------------------------------------------------------- widgets

class _RouteInputs extends StatelessWidget {
  const _RouteInputs({
    required this.pickupCtrl,
    required this.dropCtrl,
    required this.pickupFocus,
    required this.dropFocus,
    required this.active,
    required this.onChanged,
    required this.onSwap,
    required this.onClear,
  });

  final TextEditingController pickupCtrl;
  final TextEditingController dropCtrl;
  final FocusNode pickupFocus;
  final FocusNode dropFocus;
  final TripEnd active;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSwap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        PrilaSpace.lg,
        4,
        PrilaSpace.lg,
        PrilaSpace.md,
      ),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: colors.borderDefault),
      ),
      child: Row(
        children: [
          Column(
            children: [
              TripDot(color: colors.pickupGreen),
              const DashedConnector(height: 34),
              TripDot(color: colors.dropRed, square: true),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              children: [
                _field(
                  context,
                  pickupCtrl,
                  pickupFocus,
                  l10n.searchPickupHint,
                  active == TripEnd.pickup,
                ),
                const SizedBox(height: 2),
                _field(
                  context,
                  dropCtrl,
                  dropFocus,
                  l10n.searchDropHint,
                  active == TripEnd.drop,
                ),
              ],
            ),
          ),
          Tooltip(
            message: l10n.swapPlaces,
            child: Opacity(
              opacity: onSwap == null ? 0.4 : 1,
              child: PrilaPressable(
                onTap: onSwap,
                borderRadius: BorderRadius.circular(PrilaRadius.pill),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.bgPrimary,
                    border: Border.all(color: colors.borderDefault),
                  ),
                  child: Icon(
                    LucideIcons.arrowUpDown,
                    size: 18,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _field(
    BuildContext context,
    TextEditingController c,
    FocusNode f,
    String hint,
    bool isActive,
  ) {
    final colors = context.prilaColors;
    return AnimatedContainer(
      duration: PrilaMotion.fast,
      decoration: BoxDecoration(
        color: isActive ? colors.bgPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(PrilaRadius.chip),
        border: Border.all(
          color: isActive ? colors.borderStrong : Colors.transparent,
        ),
      ),
      padding: const EdgeInsets.only(left: 8),
      child: TextField(
        controller: c,
        focusNode: f,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hint,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          suffixIcon: isActive && c.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: onClear,
                  tooltip: MaterialLocalizations.of(context)
                      .deleteButtonTooltip,
                )
              : null,
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.busy = false,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    return ListTile(
      minTileHeight: 56,
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: colors.bgSecondary,
        child: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon, color: colors.textPrimary, size: 20),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      onTap: busy ? null : onTap,
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.index = 0,
    this.onSave,
    this.saveTooltip,
    this.busy = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int index;
  final VoidCallback? onSave;
  final String? saveTooltip;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final shownTitle = PlaceDisplay.title(title);
    final shownSub = PlaceDisplay.subtitle(subtitle);
    return PrilaPressable(
      onTap: busy ? null : onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: PrilaSpace.lg,
            vertical: 8,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: colors.bgSecondary,
                child: Icon(icon, size: 20, color: colors.textSecondary),
              ),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shownTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                    if (shownSub.isNotEmpty)
                      Text(
                        shownSub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (busy)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else if (onSave != null)
                IconButton(
                  icon: const Icon(LucideIcons.bookmarkPlus),
                  tooltip: saveTooltip,
                  onPressed: onSave,
                ),
            ],
          ),
        ),
      ),
    ).prilaEnter(context, index: index);
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 12, PrilaSpace.lg, 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: context.prilaColors.textSecondary,
        ),
      ),
    );
  }
}

/// Service title (icon + bold label) in a tinted pill next to the back button.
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// `Set on map` + Home / Work chips. A saved chip routes straight there; an empty one opens the map
/// picker and saves the picked spot under that label.
class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.onMap,
    required this.home,
    required this.work,
    required this.onSaved,
  });
  final VoidCallback onMap;
  final SavedPlace? home;
  final SavedPlace? work;
  final void Function(SavedLabel label, SavedPlace? saved) onSaved;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: PrilaSpace.lg,
        vertical: 4,
      ),
      child: Row(
        children: [
          _Chip(
            icon: LucideIcons.locateFixed,
            label: l10n.setOnMapShort,
            onTap: onMap,
          ),
          const SizedBox(width: PrilaSpace.sm),
          _Chip(
            icon: LucideIcons.house,
            label: l10n.savedHome,
            onTap: () => onSaved(SavedLabel.home, home),
          ),
          const SizedBox(width: PrilaSpace.sm),
          _Chip(
            icon: LucideIcons.briefcase,
            label: l10n.savedWork,
            onTap: () => onSaved(SavedLabel.work, work),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    final radius = BorderRadius.circular(PrilaRadius.pill);
    return PrilaPressable(
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        height: 48, // 48dp tap target
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: colors.bgPrimary,
          borderRadius: radius,
          border: Border.all(color: colors.borderDefault),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colors.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });
  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    return Container(
      margin: const EdgeInsets.fromLTRB(PrilaSpace.lg, 8, PrilaSpace.lg, 8),
      padding: const EdgeInsets.fromLTRB(
        PrilaSpace.lg,
        PrilaSpace.md,
        PrilaSpace.sm,
        PrilaSpace.sm,
      ),
      decoration: BoxDecoration(
        color: colors.bgSecondary,
        borderRadius: BorderRadius.circular(PrilaRadius.button),
        border: Border.all(color: colors.borderDefault),
      ),
      // Message gets the full width; the action sits underneath (a long label used to squeeze the text).
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, color: colors.textSecondary, size: 20),
              ),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: PrilaSpace.md),
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: PrilaSpace.xxxl - 4),
            child: TextButton(onPressed: onAction, child: Text(action)),
          ),
        ],
      ),
    );
  }
}
