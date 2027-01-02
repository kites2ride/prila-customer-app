import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/slide_to_confirm.dart';
import 'package:customer/features/safety/application/sos_session.dart';
import 'package:customer/features/safety/sos_flow.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Every SOS button opens SOS through here, never through [showSosSheet] directly: that sheet starts its
/// countdown the moment it opens and then alerts Prila Safety by itself, so a curious tap must not reach it.
///
/// A slide (or the two-tap fallback) opens the unchanged [showSosSheet]. An SOS that is already live for this
/// [rideId] skips the slide. The gate is local only: it reads no location, calls no server and works offline.
Future<void> openSos(
  BuildContext context,
  WidgetRef ref, {
  String? rideId,
  String? pilotName,
  String? vehicleNumber,
}) async {
  // Kept instead of the caller's context, which can be rebuilt away while the gate is open.
  final navigator = Navigator.of(context);
  final session = ref.read(sosSessionProvider);
  final live = session.active && session.rideId == rideId; // same rule as SosSheet
  if (!live) {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      isScrollControlled: true,
      useSafeArea: true,
      // A shaky, slanted slide must never drag the sheet away. Cancel, back and tapping outside still close it.
      enableDrag: false,
      showDragHandle: false,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(PrilaRadius.sheet)),
        side: BorderSide(color: context.prilaColors.borderDefault),
      ),
      builder: (_) => const SosSlideGate(),
    );
    if (confirmed != true || !navigator.mounted) return;
  }
  await showSosSheet(
    navigator.context,
    rideId: rideId,
    pilotName: pilotName,
    vehicleNumber: vehicleNumber,
  );
}

/// The "slide to start SOS" sheet. Pops `true` once the rider confirms; anything else means nothing was sent.
class SosSlideGate extends StatefulWidget {
  const SosSlideGate({super.key});

  @override
  State<SosSlideGate> createState() => _SosSlideGateState();
}

class _SosSlideGateState extends State<SosSlideGate> {
  static const _controlHeight = 56.0;
  var _tapInstead = false;
  var _closing = false;

  void _close({required bool confirmed}) {
    if (_closing) return; // one pop only, or a second one would close the page underneath
    _closing = true;
    Navigator.of(context).pop(confirmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    // Keep the thumb out of the edge strip where Android reads a swipe as "back".
    final edge = MediaQuery.systemGestureInsetsOf(context);
    final side = math.max(PrilaSpace.xl, math.max(edge.left, edge.right) + PrilaSpace.xs);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(side, PrilaSpace.xl, side, PrilaSpace.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.shieldAlert, size: 24, color: c.dropRed),
              const SizedBox(width: PrilaSpace.sm),
              Expanded(
                child: Text(
                  l10n.sosGateTitle,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: PrilaSpace.sm),
          Text(
            l10n.sosGateHelper(sosCountdownSeconds),
            style: text.bodyMedium?.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: PrilaSpace.xs),
          Text(
            l10n.sosGateNothingSent,
            style: text.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: PrilaSpace.lg),
          if (_tapInstead)
            PrilaButton(
              label: l10n.sosGateTapConfirm,
              icon: LucideIcons.siren,
              kind: PrilaButtonKind.destructive,
              minHeight: _controlHeight,
              onPressed: () => _close(confirmed: true),
            )
          else
            SlideToConfirm(
              label: l10n.sosGateSlide,
              semanticsHint: l10n.sosGateSlideHint,
              danger: true,
              height: _controlHeight,
              threshold: 0.8,
              resetOnConfirm: false,
              onConfirmed: () => _close(confirmed: true),
            ),
          const SizedBox(height: PrilaSpace.xs),
          // Single-pointer way in (WCAG 2.5.7). The confirm button takes the slider's place, not this link's, and
          // this spot goes dead: a double tap here can never start an SOS.
          Visibility(
            visible: !_tapInstead,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: c.textSecondary,
              ),
              onPressed: () => setState(() => _tapInstead = true),
              child: Text(l10n.sosGateTapInstead, textAlign: TextAlign.center),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => _close(confirmed: false),
            child: Text(l10n.cancel),
          ),
        ],
      ),
    );
  }
}
