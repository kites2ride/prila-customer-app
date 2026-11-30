import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/places/data/places_cache.dart';
import 'package:customer/features/places/data/places_repository.dart';
import 'package:customer/features/places/domain/place.dart';

class _Mem extends SecureStore {
  final m = <String, String>{};
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<void> delete(String key) async => m.remove(key);
}

const _bus = PlacePoint(
  name: 'Bus stand',
  address: 'Hanamkonda',
  lat: 17.98,
  lng: 79.55,
);
const _old = PlacePoint(name: 'Old copy', address: 'x', lat: 17.9, lng: 79.5);

/// Fails the first [failFirst] calls, then answers.
class _Flaky extends PlacesRepository {
  _Flaky({this.failFirst = 1}) : super(Dio());
  final int failFirst;
  var calls = 0;
  @override
  Future<MyPlaces> mine() async {
    calls++;
    if (calls <= failFirst) throw Exception('server cold / token refreshing');
    return const MyPlaces(recents: [_bus]);
  }
}

Future<void> settle([int ms = 60]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

ProviderContainer container(_Flaky repo, _Mem store) {
  final c = ProviderContainer(
    overrides: [
      placesRepositoryProvider.overrideWithValue(repo),
      secureStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() {
    resetMyPlacesRetries();
    myPlacesRetryDelay = (_) => Duration.zero; // no real waiting in tests
  });

  test('a failed load recovers by itself: the recents come back without any pull-to-refresh', () async {
    final repo = _Flaky();
    final c = container(repo, _Mem());
    c.listen(myPlacesProvider, (_, _) {});
    await c.read(myPlacesProvider.future).then((_) {}, onError: (_) {});
    await settle();
    expect(repo.calls, 2); // retried on its own
    expect(
      c.read(myPlacesProvider).valueOrNull?.recents.single.name,
      'Bus stand',
    );
  });

  test('while the server is failing, the copy saved on this device keeps the card on screen', () async {
    final store = _Mem()
      ..m[SecureStore.myPlacesCacheKey] = encodeMyPlaces(
        const MyPlaces(recents: [_old]),
      );
    final repo = _Flaky(failFirst: 99);
    final c = container(repo, store);
    c.listen(myPlacesProvider, (_, _) {});
    final first = await c.read(myPlacesProvider.future);
    expect(first.recents.single.name, 'Old copy'); // not an error, not empty
    expect(c.read(myPlacesProvider).hasError, isFalse);
  });

  test(
    'it does not retry forever: a long outage stops after the limit',
    () async {
      final repo = _Flaky(failFirst: 999);
      final c = container(repo, _Mem());
      c.listen(myPlacesProvider, (_, _) {});
      await c.read(myPlacesProvider.future).then((_) {}, onError: (_) {});
      await settle(300);
      expect(repo.calls, 1 + myPlacesMaxRetries);
      expect(
        c.read(myPlacesProvider).hasError,
        isTrue,
      ); // honest: nothing to show, and no battery drain
    },
  );

  test('a successful load keeps a copy for next time, but only while someone is signed in', () async {
    final signedIn = _Mem()..m[SecureStore.accessTokenKey] = 'token';
    final c1 = container(_Flaky(failFirst: 0), signedIn);
    c1.listen(myPlacesProvider, (_, _) {});
    await c1.read(myPlacesProvider.future);
    await settle();
    expect(
      decodeMyPlaces(signedIn.m[SecureStore.myPlacesCacheKey])!
          .recents
          .single
          .name,
      'Bus stand',
    );

    final signedOut = _Mem(); // e.g. a reply arriving after logout
    final c2 = container(_Flaky(failFirst: 0), signedOut);
    c2.listen(myPlacesProvider, (_, _) {});
    await c2.read(myPlacesProvider.future);
    await settle();
    expect(signedOut.m.containsKey(SecureStore.myPlacesCacheKey), isFalse);
  });
}
