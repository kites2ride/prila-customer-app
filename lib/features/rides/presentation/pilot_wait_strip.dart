import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Flat status strip shown while the pilot has arrived: free-wait countdown, then the waiting charge.
/// Derives everything from the ride's server timestamps each second, so rebuilds never reset it.
/// Renders nothing when the ride has no arrival time. [now] is injectable for tests.
class PilotWaitStrip extends StatefulWidget {
  const PilotWaitStrip({super.key, required this.ride, this.now});

  final Map<String, dynamic>? ride;
  final DateTime Function()? now;

  @override
  State<PilotWaitStrip> createState() => _PilotWaitStripState();
}

class _PilotWaitStripState extends State<PilotWaitStrip> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ride?['status'] != 'pilot_arrived')
      return const SizedBox.shrink();
    final w = waitStatus(widget.ride, (widget.now ?? DateTime.now)());
    if (w == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final accent = w.charging ? c.warnAccent : c.textSecondary;
    final msg = w.charging
        ? l10n.waitChargeActive(
            mmss(w.displaySeconds),
            rupeesExact(w.ratePaisePerMin),
          )
        : l10n.waitFreeCountdown(
            mmss(w.displaySeconds),
            rupeesExact(w.ratePaisePerMin),
          );
    return Padding(
      padding: const EdgeInsets.only(top: PrilaSpace.md),
      child: Semantics(
        container: true,
        label: msg,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: PrilaSpace.md,
            vertical: PrilaSpace.sm,
          ),
          decoration: BoxDecoration(
            color: w.charging ? c.warnSoft : null,
            borderRadius: BorderRadius.circular(PrilaRadius.input),
            border: Border.all(
              color: w.charging ? c.warnAccent : c.borderDefault,
            ),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.clock, size: 18, color: accent),
              const SizedBox(width: PrilaSpace.sm),
              Expanded(
                child: Text(
                  msg,
                  style: text.bodyMedium?.copyWith(
                    color: w.charging ? c.textPrimary : c.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
