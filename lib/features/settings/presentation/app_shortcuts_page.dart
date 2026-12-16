import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';
import 'package:customer/features/settings/data/pin_shortcut_service.dart';
import 'package:customer/features/support/presentation/support_widgets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Pin the rider's saved Favourites (Home, Work) to the phone's home screen. Nothing else is offered:
/// no generic "Book a Ride" and no unset rows. With no favourites yet the page sends the rider to add one.
class AppShortcutsPage extends ConsumerWidget {
  const AppShortcutsPage({super.key});

  Future<void> _pin(
    BuildContext context,
    WidgetRef ref, {
    required String id,
    required String label,
    required ShortcutTarget target,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(pinShortcutServiceProvider)
        .pin(id: id, shortLabel: label, longLabel: label, routeUri: target.toUri());
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          PinShortcutResult.requested => l10n.shortcutPinRequested,
          PinShortcutResult.unsupported => l10n.shortcutUnsupported,
          PinShortcutResult.error => l10n.shortcutPinError,
        }),
      ),
    );
  }

  /// Opens the favourites editor and re-reads the list when the rider comes back.
  Future<void> _addFavourite(BuildContext context, WidgetRef ref) async {
    await context.push<Object?>('/saved-places');
    ref.invalidate(myPlacesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final places = ref.watch(myPlacesProvider);

    Widget empty() => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(PrilaSpace.xxxl),
        child: PrilaMaxWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const ValueKey('shortcut-empty-icon'),
                width: 56,
                height: 56,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.borderDefault)),
                child: Icon(LucideIcons.heart, size: 24, color: c.textSecondary),
              ),
              const SizedBox(height: PrilaSpace.lg),
              Text(
                l10n.shortcutFavEmptyTitle,
                textAlign: TextAlign.center,
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: c.textPrimary),
              ),
              const SizedBox(height: PrilaSpace.sm),
              Text(
                l10n.shortcutFavEmptySub,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: PrilaSpace.xl),
              PrilaButton(
                label: l10n.shortcutAddFavourite,
                icon: LucideIcons.heart,
                minHeight: 48,
                onPressed: () => _addFavourite(context, ref),
              ),
            ],
          ),
        ),
      ),
    );

    Widget list(MyPlaces mine) {
      final rows = <Widget>[
        for (final s in mine.saved)
          _ShortcutRow(
            icon: s.label == SavedLabel.home ? LucideIcons.house : LucideIcons.briefcase,
            title: s.label == SavedLabel.home ? l10n.savedHome : l10n.savedWork,
            subtitle: s.place.address.isNotEmpty ? stripPlusCode(s.place.address) : s.place.name,
            trailing: _PinButton(
              label: l10n.shortcutPin,
              semantics: '${l10n.shortcutPin} ${s.label == SavedLabel.home ? l10n.savedHome : l10n.savedWork}',
              onTap: () => _pin(
                context,
                ref,
                id: PinShortcutService.idFor(s.label),
                label: s.label == SavedLabel.home ? l10n.shortcutRideHome : l10n.shortcutRideWork,
                target: s.label == SavedLabel.home ? ShortcutTarget.home : ShortcutTarget.work,
              ),
            ),
          ),
      ];
      // Home and Work are the only favourites the rider can save, so once both exist there is nothing to add.
      final canAddMore = SavedLabel.values.any((l) => mine.savedFor(l) == null);
      return ListView(
        padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.lg, PrilaSpace.xl),
        children: [
          PrilaMaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FlatCard(children: rows),
                if (canAddMore) ...[
                  const SizedBox(height: PrilaSpace.lg),
                  _AddAnotherButton(label: l10n.shortcutAddAnother, onTap: () => _addFavourite(context, ref)),
                ],
                const SizedBox(height: PrilaSpace.xl),
                Container(
                  padding: const EdgeInsets.all(PrilaSpace.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(PrilaRadius.card),
                    border: Border.all(color: c.borderDefault),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(LucideIcons.info, size: 18, color: c.textMuted),
                      const SizedBox(width: PrilaSpace.sm),
                      Expanded(child: Text(l10n.shortcutNote, style: text.bodySmall)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: c.bgScreen,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.lg, PrilaSpace.sm),
              child: SupportAppBar(title: l10n.appShortcuts),
            ),
            Expanded(
              child: places.when(
                loading: () => const ShimmerLoader(lines: 3),
                error: (e, _) => ErrorState(
                  message: l10n.errorGeneric,
                  onRetry: () => ref.invalidate(myPlacesProvider),
                ),
                data: (mine) => mine.saved.isEmpty ? empty() : list(mine),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddAnotherButton extends StatelessWidget {
  const _AddAnotherButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PrilaRadius.card),
            border: Border.all(color: c.borderDefault),
          ),
          child: Text(label, style: text.labelLarge?.copyWith(color: c.textPrimary, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.icon, required this.title, this.subtitle, required this.trailing});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.sm),
        child: Row(
          children: [
            Icon(icon, size: 22, color: c.textPrimary),
            const SizedBox(width: PrilaSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: c.textPrimary)),
                  if (subtitle != null) Text(subtitle!, style: text.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: PrilaSpace.sm),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _PinButton extends StatelessWidget {
  const _PinButton({required this.label, required this.semantics, required this.onTap});
  final String label;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(PrilaRadius.card),
            border: Border.all(color: c.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.pin, size: 16, color: c.textPrimary),
              const SizedBox(width: PrilaSpace.xs),
              Text(label, style: text.labelLarge?.copyWith(color: c.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}
