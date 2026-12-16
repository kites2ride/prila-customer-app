import 'package:flutter/foundation.dart' show kDebugMode, kReleaseMode, visibleForTesting;

class AppEnv {
  const AppEnv._();

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000/api/v1',
  );

  static const socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'http://10.0.2.2:4000',
  );

  static const appKind = String.fromEnvironment(
    'APP_KIND',
    defaultValue: 'customer',
  );

  /// TEMPORARY: auto-fill the OTP boxes in ALL builds, prod included (default ON).
  ///
  /// The SMS (DLT) provider is NOT bought / configured yet, so no real OTP can be sent. Until it is,
  /// the app pre-fills the code the server returns (`debugCode`, which the backend only sends while
  /// its `ALLOW_OTP_DEBUG=true`) so the team can log in and show the app to the business. If the
  /// server sends no code, random digits are shown so the boxes are never empty (they will not log in).
  ///
  /// TODO(sms): when the SMS provider is live, flip the default to false (or delete this flag and
  /// every `showDebugOtp` use) AND turn the backend's `ALLOW_OTP_DEBUG` off.
  /// SECURITY: while this and the backend flag are on, anyone can log in without owning the phone.
  /// Real-rider launch must not happen in this state. Opt out with `--dart-define=DEMO_OTP=false`.
  static const demoOtp = bool.fromEnvironment('DEMO_OTP', defaultValue: true);

  /// Show / auto-fill the server's `debugCode`: everywhere unless built with DEMO_OTP=false.
  static bool get showDebugOtp => debugOtpOverride ?? (kDebugMode || demoOtp);

  /// Tests only: `flutter test` always runs in debug mode, so this lets a test exercise the real-SMS
  /// path (empty boxes) as well as the demo prefill.
  @visibleForTesting
  static bool? debugOtpOverride;

  /// A release build must never talk plain http (or fall back to the emulator defaults above).
  /// Fails fast at start-up so a bad `--dart-define-from-file` is caught in QA, not in production.
  static void assertSecureForRelease() {
    if (!kReleaseMode) return;
    for (final url in [apiBaseUrl, socketUrl]) {
      if (!url.startsWith('https://')) {
        throw StateError(
          'Release build must use https endpoints (got "$url"). Check env/*.json.',
        );
      }
    }
  }
}
