import 'package:flutter/material.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// What the cancel sheet did. The page decides where to navigate.
enum CancelOutcome { none, cancelled, rematched }

/// Rider cancel reasons. [code] is the server's `reasonCode`.
enum CancelReason {
  longWait('LONG_WAIT_TIME', captainFault: true, canRematch: true),
  notMoving('CAPTAIN_NOT_MOVING', captainFault: true, canRematch: true),
  askedToCancel(
    'CAPTAIN_ASKED_TO_CANCEL',
    captainFault: true,
    canRematch: true,
  ),
  askedExtraMoney(
    'CAPTAIN_ASKED_EXTRA_MONEY',
    captainFault: true,
    canRematch: true,
  ),
  unreachable('CAPTAIN_UNREACHABLE', captainFault: true),
  wrongLocation('WRONG_LOCATION'),
  planChanged('PLAN_CHANGED'),
  other('OTHER'),

  /// Shakthi rides only: free, ends the ride and sends the Captain to an instant safety review.
  pilotMismatch('PILOT_IDENTITY_MISMATCH', captainFault: true);

  const CancelReason(
    this.code, {
    this.captainFault = false,
    this.canRematch = false,
  });
  final String code;

  /// Captain-side problem: always free for the rider (the server blocks that Captain for 30 min).
  final bool captainFault;

  /// "Find another Captain" is offered instead of "Keep my ride".
  final bool canRematch;

  String label(AppLocalizations l10n) => switch (this) {
    longWait => l10n.cancelReasonLongWait,
    notMoving => l10n.cancelReasonNotMoving,
    askedToCancel => l10n.cancelReasonAskedCancel,
    askedExtraMoney => l10n.cancelReasonExtraMoney,
    unreachable => l10n.cancelReasonUnreachable,
    wrongLocation => l10n.cancelReasonWrongLocation,
    planChanged => l10n.cancelReasonPlanChanged,
    other => l10n.cancelReasonOther,
    pilotMismatch => l10n.cancelReasonPilotMismatch,
  };
}

/// Statuses where a cancel is still valid. If the live ride leaves this set while a sheet is open
/// (trip started, Captain cancelled, ...) the sheet closes itself so a stale cancel is never sent.
bool _stillCancellable(String? status, {required bool searchingStage}) {
  if (searchingStage) return status == 'searching' || status == 'requested';
  return status == 'pilot_assigned' ||
      status == 'pilot_arriving' ||
      status == 'pilot_arrived';
}

Future<CancelOutcome> showCancelSearchingSheet(
  BuildContext context, {
  required String rideId,
}) async {
  final out = await showModalBottomSheet<CancelOutcome>(
    context: context,
    sheetAnimationStyle: AppTransitions.sheetStyle(context),
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PrilaRadius.sheet),
      ),
    ),
    builder: (_) => _CancelSearchingSheet(rideId: rideId),
  );
  return out ?? CancelOutcome.none;
}

Future<CancelOutcome> showCancelAssignedSheet(
  BuildContext context, {
  required String rideId,
  required int feePaise,
  VoidCallback? onEditLocations,
  VoidCallback? onCallCaptain,
  bool shakthi = false,
}) async {
  final out = await showModalBottomSheet<CancelOutcome>(
    context: context,
    sheetAnimationStyle: AppTransitions.sheetStyle(context),
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(PrilaRadius.sheet),
      ),
    ),
    builder: (_) => _CancelAssignedSheet(
      rideId: rideId,
      feePaise: feePaise,
      onEditLocations: onEditLocations,
      onCallCaptain: onCallCaptain,
      shakthi: shakthi,
    ),
  );
  return out ?? CancelOutcome.none;
}

/* ───────────────────────── Stage 1: still searching ───────────────────────── */

class _CancelSearchingSheet extends ConsumerStatefulWidget {
  const _CancelSearchingSheet({required this.rideId});
  final String rideId;

  @override
  ConsumerState<_CancelSearchingSheet> createState() =>
      _CancelSearchingSheetState();
}

class _CancelSearchingSheetState extends ConsumerState<_CancelSearchingSheet> {
  var _busy = false;
  var _closed = false;

  /// Pop at most once: the live-status listener and the cancel call can both try to close the sheet,
  /// and a second pop would remove the tracking page itself (empty navigator = black screen).
  void _close(CancelOutcome outcome) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(outcome);
  }

  Future<void> _confirm() async {
    setState(() => _busy = true);
    try {
      // Searching = no Captain yet, so any reason is free; PLAN_CHANGED is the neutral one.
      await ref
          .read(rideRepositoryProvider)
          .cancel(widget.rideId, CancelReason.planChanged.code);
      _close(CancelOutcome.cancelled);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is AppFailure ? e.message : e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    // A Captain got assigned while the sheet was open: "no fee" would no longer be true.
    ref.listen(rideSessionProvider, (_, next) {
      final status = next.valueOrNull?['status'] as String?;
      if (_busy)
        return; // our own cancel is in flight; _confirm closes the sheet
      if (status != null && !_stillCancellable(status, searchingStage: true)) {
        _close(CancelOutcome.none);
      }
    });

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          PrilaSpace.xl,
          0,
          PrilaSpace.xl,
          PrilaSpace.xl,
        ),
        // Scrolls when large text / Telugu make it taller than the screen, so neither button is ever clipped.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.cancelRequestTitle,
                style: text.titleLarge?.copyWith(fontSize: 19),
              ),
              const SizedBox(height: PrilaSpace.xs),
              Text(
                l10n.cancelRequestSubtitle,
                style: text.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: c.textMuted,
                ),
              ),
              const SizedBox(height: PrilaSpace.xl),
              PrilaButton(
                pill: true,
                minHeight: 50,
                label: l10n.keepSearching,
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(CancelOutcome.none),
              ),
              const SizedBox(height: PrilaSpace.sm),
              _OutlinedDangerButton(
                label: l10n.yesCancelRequest,
                loading: _busy,
                onPressed: _busy ? null : _confirm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/* ───────────────────────── Stage 2: Captain assigned ───────────────────────── */

class _CancelAssignedSheet extends ConsumerStatefulWidget {
  const _CancelAssignedSheet({
    required this.rideId,
    required this.feePaise,
    this.onEditLocations,
    this.onCallCaptain,
    this.shakthi = false,
  });
  final String rideId;
  final int feePaise;
  final VoidCallback? onEditLocations;
  final VoidCallback? onCallCaptain;
  final bool shakthi;

  @override
  ConsumerState<_CancelAssignedSheet> createState() =>
      _CancelAssignedSheetState();
}

class _CancelAssignedSheetState extends ConsumerState<_CancelAssignedSheet> {
  /// The mismatch reason exists only on Shakthi rides.
  List<CancelReason> get _order => [
    for (final r in CancelReason.values)
      if (r != CancelReason.pilotMismatch || widget.shakthi) r,
  ];
  CancelReason? _reason;
  final _otherCtrl = TextEditingController();
  var _busy = false;
  var _closed = false;

  @override
  void dispose() {
    _otherCtrl.dispose();
    super.dispose();
  }

  /// Pop at most once (see the searching sheet): a double pop removes the tracking page.
  void _close(CancelOutcome outcome) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(outcome);
  }

  Future<void> _submit({required bool rematch}) async {
    final reason = _reason;
    if (reason == null || _busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(rideRepositoryProvider)
          .cancel(
            widget.rideId,
            reason.code,
            reasonText: reason == CancelReason.other ? _otherCtrl.text : null,
            rematch: rematch,
          );
      _close(rematch ? CancelOutcome.rematched : CancelOutcome.cancelled);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is AppFailure ? e.message : e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final reason = _reason;
    final free = (reason?.captainFault ?? false) || widget.feePaise <= 0;
    final feeText = rupeesExact(widget.feePaise);
    final rematch = reason?.canRematch ?? false;

    // Trip started / Captain cancelled / ride ended while open: close, never submit a stale cancel.
    ref.listen(rideSessionProvider, (_, next) {
      final status = next.valueOrNull?['status'] as String?;
      if (_busy)
        return; // our own cancel/rematch is in flight; _submit closes the sheet
      if (status != null && !_stillCancellable(status, searchingStage: false)) {
        _close(CancelOutcome.none);
      }
    });

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.92,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PrilaSpace.xl,
                  0,
                  PrilaSpace.xl,
                  PrilaSpace.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.cancelWhyTitle,
                      style: text.titleLarge?.copyWith(fontSize: 20),
                    ),
                    const SizedBox(height: PrilaSpace.sm),
                    _FeePill(
                      free: free,
                      label: free
                          ? l10n.cancelFreePill
                          : l10n.cancelFeePill(feeText),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: PrilaSpace.xl,
                  ),
                  children: [
                    for (var i = 0; i < _order.length; i++) ...[
                      _ReasonRow(
                        label: _order[i].label(l10n),
                        note: _order[i] == CancelReason.pilotMismatch
                            ? l10n.cancelReasonPilotMismatchNote
                            : null,
                        selected: _order[i] == reason,
                        onTap: _busy
                            ? null
                            : () => setState(() => _reason = _order[i]),
                      ),
                      if (_order[i] == CancelReason.other)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          alignment: Alignment.topCenter,
                          child: reason == CancelReason.other
                              ? Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: PrilaSpace.md,
                                  ),
                                  child: TextField(
                                    controller: _otherCtrl,
                                    maxLines: 1,
                                    maxLength: 200,
                                    textInputAction: TextInputAction.done,
                                    buildCounter: (
                                      _, {
                                      required currentLength,
                                      required isFocused,
                                      maxLength,
                                    }) => null,
                                    decoration: InputDecoration(
                                      hintText: l10n.cancelOtherHint,
                                    ),
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      if (i != _order.length - 1)
                        Divider(height: 1, thickness: 1, color: c.dividerSoft),
                    ],
                    _Nudge(
                      reason: reason,
                      onEditLocations: widget.onEditLocations,
                      onCallCaptain: widget.onCallCaptain,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  PrilaSpace.xl,
                  PrilaSpace.md,
                  PrilaSpace.xl,
                  PrilaSpace.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PrilaButton(
                      pill: true,
                      minHeight: 50,
                      label: rematch
                          ? l10n.findAnotherCaptain
                          : l10n.keepMyRide,
                      loading: false,
                      onPressed: _busy
                          ? null
                          : rematch
                          ? () => _submit(rematch: true)
                          : () => Navigator.of(context).pop(CancelOutcome.none),
                    ),
                    const SizedBox(height: PrilaSpace.sm),
                    PrilaButton(
                      pill: true,
                      minHeight: 50,
                      kind: PrilaButtonKind.destructive,
                      label: l10n.yesCancelRide,
                      loading: _busy,
                      onPressed: reason == null || _busy
                          ? null
                          : () => _submit(rematch: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline action banner for the selected reason. Buttons render only when the action exists.
class _Nudge extends StatelessWidget {
  const _Nudge({
    required this.reason,
    this.onEditLocations,
    this.onCallCaptain,
  });
  final CancelReason? reason;
  final VoidCallback? onEditLocations;
  final VoidCallback? onCallCaptain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final (message, actionLabel, action) = switch (reason) {
      CancelReason.wrongLocation => (
        l10n.nudgeWrongLocation,
        l10n.editPickupDrop,
        onEditLocations,
      ),
      CancelReason.unreachable => (
        l10n.nudgeUnreachable,
        l10n.callCaptain,
        onCallCaptain,
      ),
      CancelReason r when r.canRematch => (l10n.nudgeFindAnother, null, null),
      _ => (null, null, null),
    };
    return AnimatedSize(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Container(
              margin: const EdgeInsets.only(
                top: PrilaSpace.md,
                bottom: PrilaSpace.sm,
              ),
              padding: const EdgeInsets.all(PrilaSpace.md),
              decoration: BoxDecoration(
                color: c.bgSecondary,
                borderRadius: BorderRadius.circular(PrilaRadius.card),
                border: Border.all(color: c.borderDefault),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: text.bodyLarge?.copyWith(
                      fontSize: 13.5,
                      color: c.textSecondary,
                    ),
                  ),
                  if (actionLabel != null && action != null) ...[
                    const SizedBox(height: PrilaSpace.sm),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PrilaSpace.sm,
                        ),
                        minimumSize: const Size(0, 44),
                        foregroundColor: c.textPrimary,
                      ),
                      onPressed: action,
                      icon: Icon(
                        reason == CancelReason.unreachable
                            ? LucideIcons.phone
                            : LucideIcons.pencil,
                        size: 18,
                      ),
                      label: Text(actionLabel, style: text.labelMedium),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({
    required this.label,
    required this.selected,
    required this.onTap,
    this.note,
  });
  final String label;
  final String? note;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: PrilaSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: text.titleSmall?.copyWith(
                          fontSize: 15,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                      if (note != null)
                        Text(
                          note!,
                          style: text.bodySmall?.copyWith(
                            fontSize: 12.5,
                            color: c.pickupGreen,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: PrilaSpace.md),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? c.brandDark : c.borderStrong,
                    width: selected ? 6.5 : 1.6,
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

class _FeePill extends StatelessWidget {
  const _FeePill({required this.free, required this.label});
  final bool free;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final bg = free ? c.pickupGreenSoft : c.dropRedSoft;
    final fg = free ? c.pickupGreen : c.dropRed;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: PrilaSpace.md,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
      ),
      child: Text(
        label,
        style: text.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Outlined 1.2px pill with a red label (stage-1 "Yes, cancel request").
class _OutlinedDangerButton extends StatelessWidget {
  const _OutlinedDangerButton({
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: c.borderDefault, width: 1.2),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PrilaSpace.xl,
                vertical: PrilaSpace.md,
              ),
              child: Center(
                child: loading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: c.dropRed,
                        ),
                      )
                    : Text(
                        label,
                        textAlign: TextAlign.center,
                        style: text.labelLarge?.copyWith(
                          color: c.dropRed,
                          fontSize: 15.5,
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
