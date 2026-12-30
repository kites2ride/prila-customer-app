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
