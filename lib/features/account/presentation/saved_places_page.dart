import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_card.dart';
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

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/home')),
        title: Text(l10n.savedPlaces),
      ),
      body: places.when(
        loading: () => const ShimmerLoader(lines: 3),
        error: (e, _) => ErrorState(message: e.toString(), onRetry: () => ref.invalidate(myPlacesProvider)),
        data: (mine) {
          if (mine.saved.isEmpty) return EmptyState(message: l10n.noSavedPlaces, icon: LucideIcons.mapPin);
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
              ],
            ),
          );
        },
      ),
    );
  }
}
