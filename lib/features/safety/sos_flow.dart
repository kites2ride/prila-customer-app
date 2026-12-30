import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/profile/application/profile_controller.dart';
import 'package:customer/features/safety/application/sos_session.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Saved emergency contacts are 10-digit Indian mobiles (see RiderProfile.cleanPhone).
const _countryCode = '91';

/// Seconds before the alert goes out on its own; the rider can send now or cancel.
const sosCountdownSeconds = 3;

/// `https://maps.google.com/?q=lat,lng` for the share message.
String sosMapsLink(double lat, double lng) =>
    'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';

/// "EMERGENCY: I need help on my Prila ride. Live location: <link> | Pilot: Name (TS09AB1234)".
String sosShareText(
  AppLocalizations l10n, {
  required double lat,
  required double lng,
  String? pilotName,
  String? vehicleNumber,
}) {
  final name = pilotName?.trim() ?? '';
  final vehicle = vehicleNumber?.trim() ?? '';
  final pilot = name.isEmpty
      ? vehicle
      : (vehicle.isEmpty ? name : '$name ($vehicle)');
  final base = l10n.sosShareMessage(sosMapsLink(lat, lng));
  return pilot.isEmpty ? base : '$base | ${l10n.sosSharePilot(pilot)}';
}

/// The one SOS flow (live ride screen and the Account tab). Opens the Emergency SOS sheet: a 3-second
/// auto-send countdown with Send now / Cancel, then live GPS sharing with Prila Safety.
/// Pass [rideId] on a live trip so Safety sees which ride; [pilotName] / [vehicleNumber] go in the share text.
Future<void> showSosSheet(
  BuildContext context, {
  String? rideId,
  String? pilotName,
  String? vehicleNumber,
}) => showModalBottomSheet<void>(
  context: context,
  sheetAnimationStyle: AppTransitions.sheetStyle(context),
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => SosSheet(
    rideId: rideId,
    pilotName: pilotName,
    vehicleNumber: vehicleNumber,
  ),
);

enum _SosPhase { countdown, sending, sent, failed }

class SosSheet extends ConsumerStatefulWidget {
  const SosSheet({super.key, this.rideId, this.pilotName, this.vehicleNumber});
  final String? rideId;
  final String? pilotName;
  final String? vehicleNumber;

  @override
  ConsumerState<SosSheet> createState() => _SosSheetState();
}

class _SosSheetState extends ConsumerState<SosSheet> {
  Timer? _countdown;
  var _secondsLeft = sosCountdownSeconds;
  late _SosPhase _phase;
  SosLocationIssue _issue = SosLocationIssue.none;
  var _sendError = false;

  @override
  void initState() {
    super.initState();
    // Re-opening during an active SOS shows the live state instead of alerting a second time.
    final session = ref.read(sosSessionProvider);
    if (session.active && session.rideId == widget.rideId) {
      _phase = _SosPhase.sent;
    } else {
      _phase = _SosPhase.countdown;
      _countdown = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() => _secondsLeft--);
        if (_secondsLeft <= 0) {
          t.cancel();
          _send();
        }
      });
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }

  Future<void> _send() async {
    if (_phase == _SosPhase.sending) return;
    _countdown?.cancel();
    HapticFeedback.heavyImpact();
    setState(() {
      _phase = _SosPhase.sending;
      _issue = SosLocationIssue.none;
      _sendError = false;
    });
    final res = await ref.read(sosLocatorProvider).capture();
    if (!mounted) return;
    final fix = res.fix;
    if (fix == null) {
      setState(() {
        _phase = _SosPhase.failed;
        _issue = res.issue;
      });
      return;
    }
    try {
      final profile = ref.read(riderProfileProvider);
      await ref
          .read(sosSessionProvider.notifier)
          .trigger(
            rideId: widget.rideId,
            fix: fix,
            emergencyContactName: profile.emergencyName,
            emergencyContactPhone: profile.emergencyPhone,
          );
      if (mounted) setState(() => _phase = _SosPhase.sent);
    } catch (_) {
      if (mounted) {
        setState(() {
          _phase = _SosPhase.failed;
          _sendError = true;
        });
      }
    }
  }

  /// The EMERGENCY message with the latest position, or null (with a snackbar) when there is no fix.
  Future<String?> _shareMessage() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var fix = ref.read(sosSessionProvider).fix;
    fix ??= (await ref.read(sosLocatorProvider).capture()).fix;
    if (fix == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.sosLocationUnavailable)),
      );
      return null;
    }
    return sosShareText(
      l10n,
      lat: fix.lat,
      lng: fix.lng,
      pilotName: widget.pilotName,
      vehicleNumber: widget.vehicleNumber,
    );
  }

  Future<void> _copyFallback(String text) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(l10n.sosShareCopied)));
  }

  Future<void> _share() async {
    final launcher = ref.read(externalLauncherProvider);
    final text = await _shareMessage();
    if (text == null || !mounted) return;
    final enc = Uri.encodeComponent(text);
    final ok =
        await launcher.open(Uri.parse('https://wa.me/?text=$enc'), external: true) ||
        await launcher.open(Uri.parse('sms:?body=$enc'));
    if (!ok && mounted) await _copyFallback(text);
  }

  /// Straight to the rider's saved emergency contact: SMS first (works without data), WhatsApp second.
  Future<void> _shareWithContact(String phone10) async {
    final launcher = ref.read(externalLauncherProvider);
    final text = await _shareMessage();
    if (text == null || !mounted) return;
    final enc = Uri.encodeComponent(text);
    final ok =
        await launcher.open(Uri.parse('sms:+$_countryCode$phone10?body=$enc')) ||
        await launcher.open(
          Uri.parse('https://wa.me/$_countryCode$phone10?text=$enc'),
          external: true,
        );
    if (!ok && mounted) await _copyFallback(text);
  }

  String _issueText(AppLocalizations l10n) {
    if (_sendError) return l10n.sosSendFailed;
    return switch (_issue) {
      SosLocationIssue.serviceOff => l10n.sosLocationOff,
      SosLocationIssue.denied => l10n.sosLocationDenied,
      SosLocationIssue.deniedForever => l10n.sosLocationDeniedForever,
      SosLocationIssue.unavailable ||
      SosLocationIssue.none => l10n.sosLocationUnavailable,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final cfg = ref.watch(supportConfigProvider);
    final session = ref.watch(sosSessionProvider);
    final launcher = ref.read(externalLauncherProvider);
    final profile = ref.watch(riderProfileProvider);
    final contactPhone = profile.emergencyPhone;
    final contactName = profile.emergencyName?.trim() ?? '';
    final sent = _phase == _SosPhase.sent;
    final canSend = _phase == _SosPhase.countdown || _phase == _SosPhase.failed;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        PrilaSpace.lg,
        0,
        PrilaSpace.lg,
        PrilaSpace.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1dp error-bordered header: unmistakable, flat, high contrast in both themes.
          Container(
            key: const Key('sos-header'),
            padding: const EdgeInsets.all(PrilaSpace.lg),
            decoration: BoxDecoration(
              color: c.dropRedSoft,
              borderRadius: BorderRadius.circular(PrilaRadius.card),
              border: Border.all(color: c.dropRed),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.shieldAlert, size: 28, color: c.dropRed),
                const SizedBox(width: PrilaSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.sosEmergencyTitle,
                        style: text.titleLarge?.copyWith(
                          color: c.dropRed,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.sosEmergencySubtitle,
                        style: text.bodyMedium?.copyWith(color: c.textPrimary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: PrilaSpace.lg),
          _status(context, l10n, session),
          const SizedBox(height: PrilaSpace.lg),
          if (canSend) ...[
            PrilaButton(
              label: l10n.sosSendNow,
              icon: LucideIcons.siren,
              kind: PrilaButtonKind.destructive,
              onPressed: _send,
            ),
            const SizedBox(height: PrilaSpace.sm),
          ],
          if (cfg.hasEmergency)
            PrilaButton(
              label: l10n.sosCallEmergency(cfg.emergencyNumber),
              icon: LucideIcons.phoneCall,
              onPressed: () =>
                  dialNumber(context, cfg.emergencyNumber, launcher: launcher),
            ),
          if (cfg.hasPhone) ...[
            const SizedBox(height: PrilaSpace.sm),
            PrilaButton(
              label: l10n.sosCallSafety,
              icon: LucideIcons.headset,
              kind: PrilaButtonKind.secondary,
              onPressed: () => dialSupport(context, cfg, launcher: launcher),
            ),
          ],
          const SizedBox(height: PrilaSpace.sm),
          PrilaButton(
            label: l10n.sosShareLocation,
            icon: LucideIcons.mapPin,
            kind: PrilaButtonKind.secondary,
            onPressed: _share,
          ),
          if (contactPhone != null && contactPhone.isNotEmpty) ...[
            const SizedBox(height: PrilaSpace.sm),
            PrilaButton(
              label: l10n.sosShareWithContact(
                contactName.isEmpty ? l10n.sosContactDefaultName : contactName,
              ),
              icon: LucideIcons.userRound,
              kind: PrilaButtonKind.secondary,
              onPressed: () => _shareWithContact(contactPhone),
            ),
          ],
          const SizedBox(height: PrilaSpace.sm),
          if (sent) ...[
            PrilaButton(
              label: l10n.sosStopSharing,
              icon: LucideIcons.shieldCheck,
              kind: PrilaButtonKind.secondary,
              onPressed: () {
                ref.read(sosSessionProvider.notifier).stop();
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: PrilaSpace.xs),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.close),
            ),
          ] else
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () {
                _countdown?.cancel();
                Navigator.of(context).pop();
              },
              child: Text(l10n.cancel),
            ),
        ],
      ),
    );
  }

  Widget _status(
    BuildContext context,
    AppLocalizations l10n,
    SosSessionState session,
  ) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    Widget box({required Widget child, Color? border}) => Container(
      key: const Key('sos-status'),
      padding: const EdgeInsets.all(PrilaSpace.md),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: border ?? c.borderDefault),
      ),
      child: child,
    );
    switch (_phase) {
      case _SosPhase.countdown:
        return box(
          child: Row(
            children: [
              Text(
                '$_secondsLeft',
                key: const Key('sos-countdown'),
                style: text.headlineMedium?.copyWith(
                  color: c.dropRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Text(
                  l10n.sosCountdown(_secondsLeft),
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      case _SosPhase.sending:
        return box(
          child: Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: c.dropRed,
                ),
              ),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Text(
                  l10n.sosSending,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      case _SosPhase.sent:
        final fix = session.fix;
        return box(
          border: c.pickupGreen,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.circleCheck, size: 22, color: c.pickupGreen),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sosSentLive,
                      key: const Key('sos-sent-pill'),
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (fix != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${fix.lat.toStringAsFixed(5)}, ${fix.lng.toStringAsFixed(5)}',
                        key: const Key('sos-coords'),
                        style: text.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      case _SosPhase.failed:
        return box(
          border: c.dropRed,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.triangleAlert, size: 22, color: c.dropRed),
              const SizedBox(width: PrilaSpace.md),
              Expanded(
                child: Text(
                  _issueText(l10n),
                  key: const Key('sos-error'),
                  style: text.bodyMedium?.copyWith(color: c.textPrimary),
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// Compact red-outlined SOS control (>= 48dp both ways). Flat, no gradient; red comes from the theme.
class SosButton extends StatelessWidget {
  const SosButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final label = AppLocalizations.of(context).sos;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: c.dropRedSoft,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PrilaRadius.pill),
          side: BorderSide(color: c.dropRed, width: 1.5),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.shieldAlert, size: 18, color: c.dropRed),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: c.dropRed),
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
