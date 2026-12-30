import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/prila_card.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Home / Work shortcuts the rider saved while searching. Tap one to book a ride there.
class SavedPlacesPage extends ConsumerWidget {
  const SavedPlacesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final places = ref.watch(myPlacesProvider);
    final services = [...(ref.watch(bootstrapProvider).valueOrNull?.services ?? const <ServiceTile>[])];

    void book(PlacePoint drop) {
      if (services.isEmpty) return;
      services.sort((a, b) => a.order.compareTo(b.order));
      final svc = services.first;
      ref.read(bookingDraftProvider.notifier).start(serviceType: svc.type, serviceName: svc.name, drop: drop);
      context.push('/book');
    }

    // Pick a spot on the map and save it under [label]. The booking draft is put back exactly as it was, so
    // saving a place never leaves a half-made booking behind.
    Future<void> add(SavedLabel label) async {
      if (services.isEmpty) return;
      services.sort((a, b) => a.order.compareTo(b.order));
      final svc = services.first;
      final notifier = ref.read(bookingDraftProvider.notifier);
      final before = ref.read(bookingDraftProvider);
      notifier.start(serviceType: svc.type, serviceName: svc.name);
      try {
        final ok = await context.push<bool>('/book/map?end=drop');
        final picked = ref.read(bookingDraftProvider).drop;
        if (ok != true || picked == null) return;
        await ref.read(placesRepositoryProvider).save(label, picked);
        ref.invalidate(myPlacesProvider);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.savedPlaceDone)));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e is AppFailure ? e.message : l10n.errorGeneric)),
          );
        }
      } finally {
        notifier.start(serviceType: before.serviceType, serviceName: before.serviceName, drop: before.drop);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/home')),
        title: Text(l10n.savedPlaces),
      ),
      body: places.when(
        loading: () => const ShimmerLoader(lines: 3),
        error: (e, _) => ErrorState(message: errorText(l10n, e), onRetry: () => ref.invalidate(myPlacesProvider)),
        data: (mine) {
          if (mine.saved.isEmpty) {
            return PrilaMaxWidth(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(PrilaSpace.xxxl),
                child: Column(
                  children: [
                    const SizedBox(height: PrilaSpace.xxxl),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(color: c.bgSecondary, shape: BoxShape.circle),
                      child: Icon(LucideIcons.mapPin, size: 30, color: c.textSecondary),
                    ),
                    const SizedBox(height: PrilaSpace.lg),
                    Text(l10n.noSavedPlaces, textAlign: TextAlign.center, style: text.bodyLarge),
                    const SizedBox(height: PrilaSpace.xl),
                    PrilaButton(label: l10n.addHome, icon: LucideIcons.house, onPressed: () => add(SavedLabel.home)),
                    const SizedBox(height: PrilaSpace.sm),
                    PrilaButton(
                      label: l10n.addWork,
                      icon: LucideIcons.briefcase,
                      kind: PrilaButtonKind.secondary,
                      onPressed: () => add(SavedLabel.work),
                    ),
                  ],
                ),
              ),
            );
          }
          return PrilaMaxWidth(
            child: ListView(
              padding: const EdgeInsets.all(PrilaSpace.lg),
              children: [
                PrilaCard(
                  padding: const EdgeInsets.symmetric(vertical: PrilaSpace.xs),
                  child: Column(
                    children: [
                      for (var i = 0; i < mine.saved.length; i++) ...[
                        if (i > 0) Divider(height: 1, indent: 64, endIndent: 16, color: c.dividerSoft),
                        ListTile(
                          minTileHeight: 64,
                          contentPadding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(color: c.brandAccentSoft, borderRadius: BorderRadius.circular(PrilaRadius.input)),
                            child: Icon(
                              mine.saved[i].label == SavedLabel.home ? LucideIcons.house : LucideIcons.briefcase,
                              size: 18,
                              color: c.brandAccent,
                            ),
                          ),
                          title: Text(
                            mine.saved[i].label == SavedLabel.home ? l10n.savedHome : l10n.savedWork,
                            style: text.titleSmall,
                          ),
                          subtitle: Text(
                            mine.saved[i].place.address.isNotEmpty ? mine.saved[i].place.address : mine.saved[i].place.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Icon(LucideIcons.chevronRight, size: 18, color: c.textMuted),
                          onTap: () => book(mine.saved[i].place),
                        ),
                      ],
                    ],
                  ),
                ),
                // The other favourite, when only one of Home / Work is saved yet.
                for (final label in SavedLabel.values)
                  if (mine.savedFor(label) == null) ...[
                    const SizedBox(height: PrilaSpace.md),
                    PrilaButton(
                      label: label == SavedLabel.home ? l10n.addHome : l10n.addWork,
                      icon: label == SavedLabel.home ? LucideIcons.house : LucideIcons.briefcase,
                      kind: PrilaButtonKind.secondary,
                      onPressed: () => add(label),
                    ),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}
