import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_auth/smart_auth.dart';

/// Reads the login OTP straight from the incoming SMS (Android SMS Retriever API: no SMS permission,
/// no consent dialog). The SMS must END with the app's 11-character signature hash, e.g.
/// `1234 is your Prila login code. Do not share it. AbCdEfGhIjK`.
///
/// Swapped for a fake in widget tests via [smsCodeSourceProvider].
abstract class SmsCodeSource {
  /// Completes with the code from the next matching SMS, or null (unsupported platform, timeout
  /// after ~5 min, cancelled, or no code in the text). Never throws.
  Future<String?> listen({required int digits});

  /// Stops a pending [listen]. Never throws.
  Future<void> cancel();

  /// The 11-char hash the SMS must end with (null off Android). Never throws.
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
      final res = await SmartAuth.instance.getSmsWithRetrieverApi(matcher: '\\b\\d{$digits}\\b');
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
      await SmartAuth.instance.removeSmsRetrieverApiListener();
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
