import 'package:dio/dio.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';
import 'package:customer/core/support/external_launcher.dart';
import 'package:customer/core/support/support_config_service.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/features/safety/data/sos_repository.dart';

/// Admin support config pinned for a test; never touches cache or network.
class FixedSupportConfig extends SupportConfigNotifier {
  FixedSupportConfig(this.cfg);
  final SupportConfig cfg;

  @override
  SupportConfig build() => cfg;

  @override
  Future<void> refresh() async {}
}

class FakeLauncher implements ExternalLauncher {
  FakeLauncher({this.canOpen = true});
  final bool canOpen;
  final opened = <Uri>[];

  /// Schemes / hosts this launcher refuses (to test the WhatsApp -> SMS fallback).
  final refuse = <String>{};

  @override
  Future<bool> open(Uri uri, {bool external = false}) async {
    if (!canOpen || refuse.contains(uri.scheme) || refuse.contains(uri.host)) {
      return false;
    }
    opened.add(uri);
    return true;
  }
}

class FakeLocator implements SosLocator {
  FakeLocator(this.result);
  SosLocationResult result;
  var calls = 0;

  @override
  Future<SosLocationResult> capture() async {
    calls++;
    return result;
  }
}

class FakeSosRepository extends SosRepository {
  FakeSosRepository() : super(Dio());
  final triggers = <({String? rideId, SosFix fix})>[];
  final updates = <({String id, SosFix fix})>[];
  final contacts = <({String? name, String? phone})>[];
  Object? triggerError;

  @override
  Future<SosAlertRef> trigger({
    String? rideId,
    required SosFix fix,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    if (triggerError != null) throw triggerError!;
    triggers.add((rideId: rideId, fix: fix));
    contacts.add((name: emergencyContactName, phone: emergencyContactPhone));
    return const SosAlertRef(id: 'sos1');
  }

  @override
  Future<void> updateLocation(String id, SosFix fix) async {
    updates.add((id: id, fix: fix));
  }
}

/// Dio adapter answering `GET /public/support-config` with [body], or failing like an offline phone.
class FakeSupportAdapter implements HttpClientAdapter {
  FakeSupportAdapter(this.body);
  final String? body;
  var requests = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    requests++;
    if (body == null) {
      throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
    }
    return ResponseBody.fromString(body!, 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// Answers every SOS call with [status] and [body], recording what the app sent.
class FakeSosAdapter implements HttpClientAdapter {
  FakeSosAdapter(this.status, this.body);
  final int status;
  final String body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(body, status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// In-memory secure storage holding a saved rider profile (e.g. with an emergency contact).
class MemSecureStore extends SecureStore {
  MemSecureStore([RiderProfile? profile]) {
    if (profile != null) m[SecureStore.riderProfileKey] = profile.encode();
  }
  final m = <String, String>{};
  @override
  Future<String?> read(String key) async => m[key];
  @override
  Future<void> write(String key, String value) async => m[key] = value;
  @override
  Future<void> delete(String key) async => m.remove(key);
}
