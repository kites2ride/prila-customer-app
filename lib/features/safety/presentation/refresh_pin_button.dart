import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/safety/data/ride_pin_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Flat 1dp-bordered "Refresh PIN" action. Confirms first (the old PIN dies at once), disables itself
/// while the request runs, then reports the new PIN through [onUpdated] and a snackbar.
class RefreshPinButton extends ConsumerStatefulWidget {
  const RefreshPinButton({super.key, required this.onUpdated});
  final ValueChanged<String> onUpdated;

  @override
  ConsumerState<RefreshPinButton> createState() => _RefreshPinButtonState();
}

class _RefreshPinButtonState extends ConsumerState<RefreshPinButton> {
  var _busy = false;

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ridePinRefreshTitle),
        content: Text(l10n.ridePinRefreshBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l10n.cancel)),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(l10n.ridePinRefresh)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final pin = await ref.read(ridePinRepositoryProvider).regenerate();
      if (!mounted) return;
      widget.onUpdated(pin);
      messenger.showSnackBar(SnackBar(content: Text(l10n.ridePinUpdated)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.ridePinRefreshFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      enabled: !_busy,
      label: l10n.ridePinRefresh,
      excludeSemantics: true,
      child: OutlinedButton.icon(
        onPressed: _busy ? null : _refresh,
        icon: _busy
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(LucideIcons.refreshCw, size: 16),
        label: Text(l10n.ridePinRefresh),
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: c.borderDefault, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PrilaRadius.input)),
        ),
      ),
    );
  }
}

/// Settings row: key icon, the rider's PIN (digits spaced), and the refresh action.
class RidePinSettingsCard extends ConsumerWidget {
  const RidePinSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final pin = ref.watch(ridePinProvider);
    final shown = pin.valueOrNull;
    return Container(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.keyRound, size: 22, color: c.textPrimary),
              const SizedBox(width: PrilaSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.ridePinLabel, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    Text(l10n.ridePinSettingsSub, style: text.bodySmall?.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: PrilaSpace.md),
              Semantics(
                label: shown == null ? l10n.ridePinLabel : '${l10n.ridePinLabel}: ${shown.split('').join(' ')}',
                excludeSemantics: true,
                child: Text(
                  shown ?? '••••',
                  style: text.headlineMedium?.copyWith(fontSize: 22, letterSpacing: 6),
                ),
              ),
            ],
          ),
          const SizedBox(height: PrilaSpace.md),
          RefreshPinButton(onUpdated: (_) => ref.invalidate(ridePinProvider)),
        ],
      ),
    );
  }
}
