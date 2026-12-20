import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/safety/data/sos_location.dart';
import 'package:customer/features/safety/data/sos_repository.dart';

/// Live location ping cadence while an SOS is active.
final sosPingIntervalProvider = Provider<Duration>(
  (_) => const Duration(seconds: 15),
);

/// Safety net: pings never run longer than this even if nothing ends the session.
const _maxSession = Duration(hours: 4);

class SosSessionState {
  const SosSessionState({this.alertId, this.rideId, this.fix});
  final String? alertId;
  final String? rideId;
  final SosFix? fix;
  bool get active => alertId != null;
}

/// The one active SOS. Lives above any screen: pings continue while the ride stays in SOS mode, even if the
/// sheet is closed, and stop on [stop], on a terminal ride, on a server "gone" answer, or on dispose.
class SosSessionNotifier extends Notifier<SosSessionState> {
  Timer? _timer;
  DateTime? _startedAt;
  var _pinging = false;

  @override
  SosSessionState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SosSessionState();
  }

  /// Creates the alert on the server and starts pinging. Throws on network / server failure.
  Future<void> trigger({
    String? rideId,
    required SosFix fix,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) async {
    final alert = await ref
        .read(sosRepositoryProvider)
        .trigger(
          rideId: rideId,
          fix: fix,
          emergencyContactName: emergencyContactName,
          emergencyContactPhone: emergencyContactPhone,
        );
    state = SosSessionState(alertId: alert.id, rideId: rideId, fix: fix);
    _startedAt = DateTime.now();
    _timer?.cancel();
    _timer = Timer.periodic(ref.read(sosPingIntervalProvider), (_) => _ping());
  }

  Future<void> _ping() async {
    final id = state.alertId;
    if (id == null || _pinging) return;
    if (DateTime.now().difference(_startedAt ?? DateTime.now()) > _maxSession) {
      return stop();
    }
    _pinging = true;
    try {
      final res = await ref.read(sosLocatorProvider).capture();
      final fix = res.fix;
      if (fix == null || state.alertId != id) return;
      await ref.read(sosRepositoryProvider).updateLocation(id, fix);
      if (state.alertId == id) {
        state = SosSessionState(alertId: id, rideId: state.rideId, fix: fix);
      }
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      // The alert is gone / closed on the server: nothing left to update.
      if (code == 404 || code == 409 || code == 410) stop();
    } catch (_) {
      /* one missed ping is fine; the next one retries */
    } finally {
      _pinging = false;
    }
  }

  /// Ends SOS mode. Pass [rideId] to stop only when the session belongs to that ride.
  void stop({String? rideId}) {
    if (rideId != null && state.rideId != rideId) return;
    _timer?.cancel();
    _timer = null;
    state = const SosSessionState();
  }
}

final sosSessionProvider =
    NotifierProvider<SosSessionNotifier, SosSessionState>(
      SosSessionNotifier.new,
    );
