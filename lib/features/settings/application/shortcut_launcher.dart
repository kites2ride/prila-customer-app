import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/config/bootstrap_models.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/features/booking/application/booking_draft.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';
import 'package:customer/features/settings/application/shortcut_target.dart';

/// What the screen should do after a shortcut was resolved.
class ShortcutPlan {
  const ShortcutPlan({this.route, this.openRidesTab = false, this.placeMissing = false});

  /// Route to push (the booking search, drop pre-filled when the place was found); null = stay.
  final String? route;
  final bool openRidesTab;

  /// The Home / Work / place the shortcut points to is gone: search opened empty instead.
  final bool placeMissing;
}

/// Turns a [ShortcutTarget] into booking state + a [ShortcutPlan]. Navigation stays in the widget.
class ShortcutLauncher {
  ShortcutLauncher(this._ref);
  final Ref _ref;

  Future<ShortcutPlan> resolve(ShortcutTarget target) async {
    if (target.kind == ShortcutKind.rides) {
      return const ShortcutPlan(openRidesTab: true);
    }
    final services = [
      ...(_ref.read(bootstrapProvider).valueOrNull?.services ??
          const <ServiceTile>[]),
    ]..sort((a, b) => a.order.compareTo(b.order));
    if (services.isEmpty) return const ShortcutPlan();
    final svc = services.first;

    PlacePoint? drop;
    var missing = false;
    if (target.kind != ShortcutKind.book) {
      MyPlaces? mine;
      try {
        mine = await _ref.read(myPlacesProvider.future);
      } catch (_) {
        mine = null;
      }
      drop = target.resolveDrop(mine);
      missing = drop == null;
    }
    _ref
        .read(bookingDraftProvider.notifier)
        .start(
          serviceType: svc.type,
          serviceName: svc.name,
          drop: drop,
          resetPickup: drop != null,
        );
    return ShortcutPlan(route: '/book', placeMissing: missing);
  }
}

final shortcutLauncherProvider = Provider<ShortcutLauncher>(
  (ref) => ShortcutLauncher(ref),
);
