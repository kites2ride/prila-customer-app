import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_auth/smart_auth.dart';

/// Google's Phone Number Hint (Android "Choose a phone number" sheet, Play services; no permission).
/// There is no equivalent sheet on iOS — there the phone field's `autofillHints` let the keyboard
/// suggestion bar offer the user's own number.
///
/// Swapped for a fake in widget tests via [phoneHintSourceProvider].
abstract class PhoneHintSource {
  /// Shows the hint sheet and completes with the picked number exactly as Play services returns it
  /// (usually E.164, e.g. `+919603154199`), or null (unsupported platform, dismissed, no SIM number,
  /// or any error). Never throws.
  Future<String?> request();
}

final phoneHintSourceProvider = Provider<PhoneHintSource>((_) => const SmartAuthPhoneHintSource());

class SmartAuthPhoneHintSource implements PhoneHintSource {
  const SmartAuthPhoneHintSource();

  static bool get _supported {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    // `flutter test` reports android as the target platform; keep widget tests away from the plugin.
    try {
      return !Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> request() async {
    if (!_supported) return null;
    try {
      final res = await SmartAuth.instance.requestPhoneNumberHint();
      final number = res.isSuccess ? res.data : null;
      return number == null || number.trim().isEmpty ? null : number;
    } catch (_) {
      return null;
    }
  }
}

/// Normalises a hinted number to a 10-digit Indian mobile (`[6-9]` + 9 digits): strips spaces,
/// dashes, dots and brackets, then a leading `+91`, `91` (12 digits) or `0` (11 digits).
/// Returns null for anything else (landlines, foreign numbers, garbage).
String? normalizeIndianMobile(String? raw) {
  if (raw == null) return null;
  var s = raw.replaceAll(RegExp(r'[\s\-().]'), '');
  if (s.startsWith('+91')) {
    s = s.substring(3);
  } else if (s.length == 12 && s.startsWith('91')) {
    s = s.substring(2);
  } else if (s.length == 11 && s.startsWith('0')) {
    s = s.substring(1);
  }
  return RegExp(r'^[6-9]\d{9}$').hasMatch(s) ? s : null;
}
