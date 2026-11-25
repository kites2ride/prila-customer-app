import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/location/location_service.dart';
import 'package:customer/features/places/data/places_repository.dart';

/// Human-readable address of where the rider is now, for the Home header ("Pickup from …").
///
/// - Never asks for permission (onboarding / search do that); no permission → null.
/// - One reverse-geocode per app session (the provider is kept alive); pull-to-refresh invalidates it.
/// - Any failure → null, so the header falls back to "Current location" instead of an error.
final currentAreaProvider = FutureProvider<String?>((ref) async {
  final loc = await ref.read(locationServiceProvider).current(request: false);
  if (loc is! LocationOk) return null;
  try {
    final a = await ref
        .read(placesRepositoryProvider)
        .reverse(loc.position.latitude, loc.position.longitude);
    final t = a?.trim();
    return (t == null || t.isEmpty) ? null : t;
  } catch (_) {
    return null;
  }
});
