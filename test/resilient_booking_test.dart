import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/rides/application/ride_session.dart';
import 'package:customer/features/rides/data/pending_booking.dart';
import 'package:customer/features/rides/data/ride_repository.dart';

/// In-memory stand-in for the keystore-backed store.
class _MemStore extends SecureStore {
  final data = <String, String>{};
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> delete(String key) async => data.remove(key);
}

typedef _Handler = FutureOr<ResponseBody> Function(RequestOptions o);

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final _Handler handler;
  final calls = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    calls.add(o);
    return handler(o);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {Headers.contentTypeHeader: ['application/json']},
);

DioException _timeout(RequestOptions o) =>
    DioException(requestOptions: o, type: DioExceptionType.receiveTimeout);

(RideRepository, _Adapter, _MemStore) _repo(_Handler h) {
  final a = _Adapter(h);
  final dio = Dio(BaseOptions(baseUrl: 'http://x'))..httpClientAdapter = a;
  final store = _MemStore();
  return (RideRepository(dio, pending: PendingBookingStore(store)), a, store);
}

String _key(_Adapter a, int i) => (a.calls.where((c) => c.method == 'POST').toList()[i].data as Map)['idempotencyKey'] as String;

void main() {
  group('persisted idempotency key', () {
    test('the key is stored before sending and reused by a retry after a timeout', () async {
      var n = 0;
      final (repo, a, store) = _repo((o) {
        if (o.method == 'POST') {
          if (++n == 1) throw _timeout(o);
          return _json({'id': 'r1'});
        }
        return _json({'ride': null}); // GET /rides/active: nothing created
      });

      await expectLater(repo.bookResilient(quoteId: 'q1'), throwsA(isA<NetworkFailure>()));
      expect(store.data[SecureStore.pendingBookingKey], isNotNull, reason: 'kept for the retry');

      final ride = await repo.bookResilient(quoteId: 'q1');
      expect(ride['id'], 'r1');
      expect(_key(a, 1), _key(a, 0));
      expect(store.data[SecureStore.pendingBookingKey], isNull, reason: 'cleared on success');
    });

    test('a restart (new repository, same store) reuses the stored key', () async {
      final store = _MemStore();
      RideRepository mk(_Adapter a) =>
          RideRepository(Dio(BaseOptions(baseUrl: 'http://x'))..httpClientAdapter = a, pending: PendingBookingStore(store));
      final a1 = _Adapter((o) => o.method == 'POST' ? throw _timeout(o) : _json({'ride': null}));
      await expectLater(mk(a1).bookResilient(quoteId: 'q1'), throwsA(isA<NetworkFailure>()));
      final a2 = _Adapter((o) => _json({'id': 'r9'}));
      await mk(a2).bookResilient(quoteId: 'q1');
      expect(_key(a2, 0), _key(a1, 0));
    });

    test('a different quote gets a new key; an expired record is replaced', () async {
      final store = PendingBookingStore(_MemStore());
      final t0 = DateTime(2026, 1, 1, 10);
      final a = await store.keyFor('q1', now: t0);
      expect((await store.keyFor('q2', now: t0)).idempotencyKey, isNot(a.idempotencyKey));
      final again = await store.keyFor('q1', now: t0.add(const Duration(minutes: 1)));
      expect(again.idempotencyKey, isNot(a.idempotencyKey)); // q2 replaced q1's record
      final stale = await store.keyFor('q1', now: t0.add(const Duration(hours: 1)));
      expect(stale.idempotencyKey, isNot(again.idempotencyKey));
    });

    test('a coded server error is final: the key is cleared', () async {
      final (repo, _, store) = _repo((o) => _json({'ok': false, 'error': {'code': 'QUOTE_EXPIRED', 'message': 'x'}}, 400));
      await expectLater(repo.bookResilient(quoteId: 'q1'), throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'QUOTE_EXPIRED')));
      expect(store.data[SecureStore.pendingBookingKey], isNull);
    });
  });

  group('timeout catch-up via GET /rides/active', () {
    test('opens a ride the server already created instead of failing', () async {
      final (repo, a, store) = _repo((o) {
        if (o.method == 'POST') throw _timeout(o);
        return _json({
          'ride': {'id': 'made', 'status': 'searching', 'createdAt': DateTime.now().toIso8601String()},
        });
      });
      final ride = await repo.bookResilient(quoteId: 'q1');
      expect(ride['id'], 'made');
      expect(a.calls.map((c) => '${c.method} ${c.path}'), ['POST /rides', 'GET /rides/active']);
      expect(store.data[SecureStore.pendingBookingKey], isNull);
    });

    test('ignores an older / finished active ride and surfaces the network error', () async {
      final old = DateTime.now().subtract(const Duration(hours: 2)).toIso8601String();
      for (final ride in [
        {'id': 'old', 'status': 'in_progress', 'createdAt': old},
        {'id': 'done', 'status': 'completed', 'createdAt': DateTime.now().toIso8601String()},
      ]) {
        final (repo, _, store) = _repo((o) {
          if (o.method == 'POST') throw _timeout(o);
          return _json({'ride': ride});
        });
        await expectLater(repo.bookResilient(quoteId: 'q1'), throwsA(isA<NetworkFailure>()));
        expect(store.data[SecureStore.pendingBookingKey], isNotNull);
      }
    });
  });

  group('monotonic ride snapshots', () {
    Map<String, dynamic> ride(String status, String at, {String id = 'r1'}) =>
        {'id': id, 'status': status, 'updatedAt': at};

    test('isStale compares updatedAt of the same ride only', () {
      final cur = ride('pilot_arriving', '2026-01-01T10:00:05Z');
      expect(RideSessionController.isStale(cur, ride('searching', '2026-01-01T10:00:01Z')), isTrue);
      expect(RideSessionController.isStale(cur, ride('pilot_arriving', '2026-01-01T10:00:05Z')), isFalse);
      expect(RideSessionController.isStale(cur, ride('in_progress', '2026-01-01T10:00:09Z')), isFalse);
      expect(RideSessionController.isStale(cur, ride('searching', '2026-01-01T09:00:00Z', id: 'r2')), isFalse);
      expect(RideSessionController.isStale(cur, {'id': 'r1', 'status': 'x'}), isFalse);
      expect(RideSessionController.isStale(null, cur), isFalse);
    });

    test('a slow older response cannot revert the applied state', () async {
      final slow = Completer<Map<String, dynamic>>();
      var call = 0;
      final repo = _SeqRepo((id) {
        call++;
        if (call == 1) return slow.future; // slow, older snapshot
        return Future.value(ride('pilot_arriving', '2026-01-01T10:00:05Z'));
      });
      final c = ProviderContainer(overrides: [rideRepositoryProvider.overrideWithValue(repo)]);
      addTearDown(c.dispose);
      final ctl = c.read(rideSessionProvider.notifier);

      ctl.applySnapshot(ride('pilot_arriving', '2026-01-01T10:00:05Z'));
      final first = ctl.watch('r1'); // first tick is the slow one
      slow.complete(ride('searching', '2026-01-01T10:00:01Z'));
      await first;
      expect(c.read(rideSessionProvider).value!['status'], 'pilot_arriving');

      expect(ctl.applySnapshot(ride('searching', '2026-01-01T10:00:02Z')), isFalse);
      expect(ctl.applySnapshot(ride('in_progress', '2026-01-01T10:00:09Z')), isTrue);
      expect(c.read(rideSessionProvider).value!['status'], 'in_progress');
    });
  });
}

class _SeqRepo extends RideRepository {
  _SeqRepo(this._get) : super(Dio());
  final Future<Map<String, dynamic>> Function(String id) _get;
  @override
  Future<Map<String, dynamic>> get(String id) => _get(id);
}
