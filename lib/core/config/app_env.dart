import 'package:flutter/foundation.dart' show kReleaseMode;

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
