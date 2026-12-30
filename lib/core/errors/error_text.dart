import 'dart:io' show SocketException;

import 'package:dio/dio.dart';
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
    'ACCOUNT_DELETED' => l10n.accountDeletedLoginError,
    _ => null,
  };
}

/// Localized line for any failed load/action, so raw exception text (`e.toString()`) never reaches
/// the screen. Network trouble → "No internet connection", 401 → sign in again, 429 → wait, else generic.
String errorText(AppLocalizations l10n, Object error) {
  if (error is NetworkFailure || error is SocketException) return l10n.noInternet;
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return l10n.noInternet;
      default:
        final status = error.response?.statusCode;
        if (status == 401) return l10n.errorSignInAgain;
        if (status == 429) return l10n.errorTooManyRequests;
        return l10n.errorGeneric;
    }
  }
  if (error is AppFailure && error.code == 'ACCOUNT_DELETED') return l10n.accountDeletedLoginError;
  if (error is UnauthorizedFailure) return l10n.errorSignInAgain;
  if (error is RateLimitFailure) return l10n.errorTooManyRequests;
  return l10n.errorGeneric;
}
