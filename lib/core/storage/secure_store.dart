import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

class SecureStore {
  SecureStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const accessTokenKey = 'access_token';
  static const phoneKey = 'rider_phone';
  static const refreshTokenKey = 'refresh_token';
  static const bootstrapCacheKey = 'bootstrap_cache';
  static const permissionsDoneKey = 'permissions_done';
  static const profileDoneKey = 'profile_done';
  /// '1' once the server says Basic Details are done, '0' while they are not. Missing = an older install
  /// (the server still refuses bookings until the profile is complete).
  static const profileCompletedKey = 'profile_completed';
  /// '1' once the Student Perks showcase has been shown on this device (cleared on sign-out).
  static const studentShowcaseSeenKey = 'student_showcase_seen';
  static const updatePromptedKey = 'update_prompted_build';
  static const riderProfileKey = 'rider_profile';
  static const memberSinceKey = 'member_since';
  static const myPlacesCacheKey = 'my_places_cache';
  /// JSON of the booking request still waiting for an answer (idempotency key + quote id).
  static const pendingBookingKey = 'pending_booking';

  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  Future<String?> read(String key) => _storage.read(key: key);
  Future<void> delete(String key) => _storage.delete(key: key);

  Future<void> clearSession() async {
    await delete(accessTokenKey);
    await delete(refreshTokenKey);
    await delete(phoneKey);
    await delete(profileCompletedKey);
    await delete(studentShowcaseSeenKey);
    await delete(riderProfileKey);
    await delete(memberSinceKey);
    await delete(myPlacesCacheKey);
    await delete(pendingBookingKey);
  }
}
