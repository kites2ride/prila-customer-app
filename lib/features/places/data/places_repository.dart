import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/places/data/places_cache.dart';
import 'package:customer/features/places/domain/place.dart';

final placesRepositoryProvider = Provider<PlacesRepository>(
  (ref) => PlacesRepository(ref.watch(dioProvider)),
);

/// The copy saved on this device by the last successful load. Home shows it instantly while the
/// network refreshes it, so recent places never "load" from scratch.
final cachedMyPlacesProvider = FutureProvider<MyPlaces?>((ref) async {
  try {
    return decodeMyPlaces(
      await ref.read(secureStoreProvider).read(SecureStore.myPlacesCacheKey),
    );
  } catch (_) {
    return null;
  }
});

/// Consecutive failed loads of [myPlacesProvider]. Resets on success.
int _myPlacesFailures = 0;

/// Wait before retry number [failures] (1-based): 3 s, 6 s, 12 s, 24 s, 48 s, then give up until the
/// next refresh. Replaceable in tests.
Duration Function(int failures) myPlacesRetryDelay = (failures) =>
    Duration(seconds: 3 * (1 << (failures - 1)));
const myPlacesMaxRetries = 5;

/// Test hook: forget failures from a previous test.
void resetMyPlacesRetries() => _myPlacesFailures = 0;

/// Saved + recent places (free, from our DB). Refresh after saving or completing a ride.
///
/// Not autoDispose: the last answer stays in memory while the rider moves around the app, and a refresh
/// replaces it quietly. Because nothing disposes it, a failed load would otherwise stay failed, so a
/// failure (1) keeps showing the copy saved on this device and (2) retries by itself, a few times with a
/// growing delay. Cleared on logout.
final myPlacesProvider = FutureProvider<MyPlaces>((ref) async {
  final store = ref.read(secureStoreProvider);
  try {
    final fresh = await ref.watch(placesRepositoryProvider).mine();
    _myPlacesFailures = 0;
    // Save the on-device copy in the background: never make the rider wait for storage I/O.
    unawaited(_saveMyPlacesCopy(store, fresh));
    return fresh;
  } catch (_) {
    if (_myPlacesFailures < myPlacesMaxRetries) {
      _myPlacesFailures++;
      final retry = Timer(
        myPlacesRetryDelay(_myPlacesFailures),
        ref.invalidateSelf,
      );
      ref.onDispose(retry.cancel);
    }
    // Keep what the rider already sees; with no copy yet there is nothing to show but the error.
    final copy = await _readMyPlacesCopy(store);
    if (copy != null) return copy;
    rethrow;
  }
});

Future<MyPlaces?> _readMyPlacesCopy(SecureStore store) async {
  try {
    return decodeMyPlaces(await store.read(SecureStore.myPlacesCacheKey));
  } catch (_) {
    return null;
  }
}

Future<void> _saveMyPlacesCopy(SecureStore store, MyPlaces places) async {
  try {
    // Only keep a copy while someone is signed in (a late reply must not outlive a logout).
    if ((await store.read(SecureStore.accessTokenKey)) != null) {
      await store.write(SecureStore.myPlacesCacheKey, encodeMyPlaces(places));
    }
  } catch (_) {
    // the copy is a nicety, never a failure
  }
}

/// All Google lookups go through our backend (`/maps/*`) — the app never holds the server key.
class PlacesRepository {
  PlacesRepository(this._dio);
  final Dio _dio;

  /// New session token per search session (UUID v4). Ends with [place].
  static String newSessionToken() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<List<PlaceSuggestion>> autocomplete({
    required String query,
    required String sessionToken,
    double? lat,
    double? lng,
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/maps/autocomplete',
        queryParameters: {
          'q': query,
          'sessionToken': sessionToken,
          if (lat != null && lng != null) ...{'lat': lat, 'lng': lng},
        },
        cancelToken: cancelToken,
      );
      final items = res.data?['suggestions'] as List? ?? const [];
      return items
          .whereType<Map>()
          .map((e) => PlaceSuggestion.fromJson(e.cast<String, dynamic>()))
          .toList();
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Resolves a Google suggestion. [name] comes from the suggestion (we don't pay for displayName).
  Future<PlacePoint> place({
    required String placeId,
    required String name,
    String? sessionToken,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/maps/place',
        queryParameters: {'placeId': placeId, 'sessionToken': ?sessionToken},
      );
      final d = res.data ?? const {};
      return PlacePoint(
        name: name,
        address: d['address'] as String? ?? '',
        lat: (d['lat'] as num).toDouble(),
        lng: (d['lng'] as num).toDouble(),
      );
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// Address for a map point; null address when Google has nothing there.
  Future<String?> reverse(
    double lat,
    double lng, {
    CancelToken? cancelToken,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/maps/reverse',
        queryParameters: {'lat': lat, 'lng': lng},
        cancelToken: cancelToken,
      );
      return res.data?['address'] as String?;
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<MyPlaces> mine() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/places/mine');
      return parseMyPlaces(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  Future<void> save(SavedLabel label, PlacePoint p) async {
    try {
      await _dio.put<Map<String, dynamic>>(
        '/places/saved/${label.name}',
        data: p.toJson(),
      );
    } catch (e) {
      throw mapDioError(e);
    }
  }
}
