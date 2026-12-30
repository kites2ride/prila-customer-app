import 'package:flutter/foundation.dart' show kReleaseMode, visibleForTesting;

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

  /// Opt-in demo auto-fill of the OTP boxes. OFF in every build, debug included: riders type the code
  /// from the SMS (MSG91). Only `--dart-define=DEMO_OTP=true` pre-fills the `debugCode` a non-production
  /// backend returns (it sends one only with ALLOW_OTP_DEBUG / DEMO_OTP_AUTOFILL). Never for store builds.
  static const demoOtp = bool.fromEnvironment('DEMO_OTP', defaultValue: false);

  /// Show / auto-fill the server's `debugCode`: only when built with DEMO_OTP=true.
  static bool get showDebugOtp => debugOtpOverride ?? demoOtp;

  /// Tests only: `flutter test` always runs in debug mode, so this lets a test exercise the real-SMS
  /// path (empty boxes) as well as the demo prefill.
  @visibleForTesting
  static bool? debugOtpOverride;

  /// A release build must never talk plain http (or fall back to the emulator defaults above), and
  /// must never be built with `DEMO_OTP=true` (OTP auto-fill is for demos/QA only).
  /// Fails fast at start-up so a bad `--dart-define-from-file` is caught in QA, not in production.
  /// The named parameters exist only so tests can exercise the release path.
  static void assertSecureForRelease({
    bool release = kReleaseMode,
    bool demo = demoOtp,
    List<String>? urls,
  }) {
    if (!release) return;
    if (demo) {
      throw StateError(
        'Release build must not use DEMO_OTP=true (OTP auto-fill is for demos only). Check env/*.json.',
      );
    }
    for (final url in urls ?? const [apiBaseUrl, socketUrl]) {
      if (!url.startsWith('https://')) {
        throw StateError(
          'Release build must use https endpoints (got "$url"). Check env/*.json.',
        );
      }
    }
  }
}
