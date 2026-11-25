import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';

final riderProfileProvider =
    StateNotifierProvider<RiderProfileController, RiderProfile>(
      (ref) => RiderProfileController(ref.watch(secureStoreProvider)),
    );

/// On-device profile (name, email, gender, date of birth, emergency contact), kept in secure storage
/// because it is personal data. Cleared on logout via [SecureStore.clearSession].
class RiderProfileController extends StateNotifier<RiderProfile> {
  RiderProfileController(this._store) : super(RiderProfile.empty) {
    _load();
  }

  final SecureStore _store;

  Future<void> _load() async {
    try {
      final loaded = RiderProfile.decode(
        await _store.read(SecureStore.riderProfileKey),
      );
      // A save that raced the first read wins.
      if (state == RiderProfile.empty) state = loaded;
    } catch (_) {
      // keep empty
    }
  }

  Future<void> update(RiderProfile Function(RiderProfile) change) async {
    state = change(state);
    try {
      await _store.write(SecureStore.riderProfileKey, state.encode());
    } catch (_) {
      // stays in memory for this session
    }
  }
}
