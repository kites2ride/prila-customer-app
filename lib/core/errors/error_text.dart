import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Localized line for a failed OTP request / resend or verify, keyed on the server's error `code`,
/// or null when [error] is not a known OTP code (callers then fall back to their generic text).
String? otpErrorText(AppLocalizations l10n, Object error) {
  if (error is! AppFailure) return null;
  return switch (error.code) {
    'SMS_SEND_FAILED' => l10n.otpSendFailed,
    'OTP_COOLDOWN' => l10n.otpCooldown,
    'OTP_RATE_LIMITED' || 'OTP_REQUEST_LIMIT' || 'OTP_LOCKED' => l10n.otpRateLimited,
    'OTP_EXPIRED' => l10n.otpExpired,
    'OTP_INVALID' => l10n.otpInvalid,
    _ => null,
  };
}
