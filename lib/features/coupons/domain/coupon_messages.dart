import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Rider-facing text for a failed coupon call. The words always come from the app's own English /
/// Telugu strings (never the server's English sentence), keyed on the stable error code.
///
/// Codes follow the backend: COUPONS_DISABLED and COUPON_* from `/coupons/validate` and `POST /rides`.
/// `COUPON_DAY_NOT_ALLOWED` and `COUPON_STUDENTS_ONLY` are accepted as aliases of the server's
/// COUPON_NOT_TODAY and the students flavour of COUPON_AUDIENCE.
String couponErrorMessage(AppLocalizations l10n, Object? error) {
  if (error is NetworkFailure) return l10n.noInternet;
  final code = error is AppFailure ? error.code : (error is String ? error : null);
  return switch (code) {
    'COUPONS_DISABLED' => l10n.couponErrDisabled,
    'COUPON_INVALID' || 'COUPON_CODE_INVALID' => l10n.couponErrInvalid,
    'COUPON_NOT_STARTED' => l10n.couponErrNotStarted,
    'COUPON_EXPIRED' => l10n.couponErrExpired,
    'COUPON_EXHAUSTED' => l10n.couponErrExhausted,
    'COUPON_NOT_TODAY' || 'COUPON_DAY_NOT_ALLOWED' => l10n.couponErrNotToday,
    'COUPON_NOT_APPLICABLE' => l10n.couponErrNotApplicable,
    'COUPON_MIN_FARE' => l10n.couponErrMinFare,
    'COUPON_SHAKTHI_ONLY' => l10n.couponErrShakthiOnly,
    'COUPON_STUDENTS_ONLY' => l10n.couponErrStudentsOnly,
    'COUPON_AUDIENCE' => l10n.couponErrAudience,
    'COUPON_USER_LIMIT' => l10n.couponErrUserLimit,
    'COUPON_DAILY_LIMIT' => l10n.couponErrDailyLimit,
    'COUPON_STACKING_NOT_ALLOWED' => l10n.couponErrStacking,
    _ => l10n.couponErrGeneric,
  };
}

/// Every code [couponErrorMessage] knows, for tests and docs.
const couponErrorCodes = <String>[
  'COUPONS_DISABLED',
  'COUPON_INVALID',
  'COUPON_NOT_STARTED',
  'COUPON_EXPIRED',
  'COUPON_EXHAUSTED',
  'COUPON_NOT_TODAY',
  'COUPON_DAY_NOT_ALLOWED',
  'COUPON_NOT_APPLICABLE',
  'COUPON_MIN_FARE',
  'COUPON_SHAKTHI_ONLY',
  'COUPON_STUDENTS_ONLY',
  'COUPON_AUDIENCE',
  'COUPON_USER_LIMIT',
  'COUPON_DAILY_LIMIT',
  'COUPON_STACKING_NOT_ALLOWED',
];
