import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_auth/smart_auth.dart';

/// Reads the login OTP from the incoming SMS with the Android SMS User Consent API: no SMS permission
/// and no change to the SMS text. Play services shows one "Allow" sheet for the message; after it the
/// code is ours. (The zero-tap SMS Retriever API only fires when the SMS ends with the app's 11-character
/// hash, so it needs a DLT template per app.)
///
/// Swapped for a fake in widget tests via [smsCodeSourceProvider].
abstract class SmsCodeSource {
  /// Completes with the code from the next matching SMS, or null (unsupported platform, timeout
  /// after ~5 min, declined, cancelled, or no code in the text). Never throws.
  Future<String?> listen({required int digits});

  /// Stops a pending [listen]. Never throws.
  Future<void> cancel();

  /// The 11-char hash a future zero-tap SMS template must end with (null off Android). Never throws.
  Future<String?> appSignature();
}

final smsCodeSourceProvider = Provider<SmsCodeSource>((_) => const SmartAuthSmsCodeSource());

class SmartAuthSmsCodeSource implements SmsCodeSource {
  const SmartAuthSmsCodeSource();

  static bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<String?> listen({required int digits}) async {
    if (!_supported) return null;
    try {
      final res = await SmartAuth.instance.getSmsWithUserConsentApi(matcher: '\\b\\d{$digits}\\b');
      final code = res.isSuccess ? res.data?.code : null;
      return code != null && code.length == digits ? code : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cancel() async {
    if (!_supported) return;
    try {
      await SmartAuth.instance.removeUserConsentApiListener();
    } catch (_) {}
  }

  @override
  Future<String?> appSignature() async {
    if (!_supported) return null;
    try {
      final res = await SmartAuth.instance.getAppSignature();
      return res.isSuccess ? res.data : null;
    } catch (_) {
      return null;
    }
  }
}
