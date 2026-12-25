import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/l10n/app_localizations_en.dart';
import 'package:customer/l10n/app_localizations_te.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final en = AppLocalizationsEn();
  final te = AppLocalizationsTe();

  test('maps OTP server codes to localized text', () {
    expect(otpErrorText(en, const ServerFailure('x', code: 'SMS_SEND_FAILED')), en.otpSendFailed);
    expect(otpErrorText(en, const RateLimitFailure('x', code: 'OTP_COOLDOWN')), en.otpCooldown);
    expect(otpErrorText(en, const RateLimitFailure('x', code: 'OTP_REQUEST_LIMIT')), en.otpRateLimited);
    expect(otpErrorText(en, const RateLimitFailure('x', code: 'OTP_RATE_LIMITED')), en.otpRateLimited);
    expect(otpErrorText(en, const ServerFailure('x', code: 'OTP_EXPIRED')), en.otpExpired);
    expect(otpErrorText(te, const ServerFailure('x', code: 'SMS_SEND_FAILED')), te.otpSendFailed);
    expect(te.otpSendFailed, isNot(en.otpSendFailed));
    expect(otpErrorText(en, const ServerFailure('x', code: 'OTHER')), isNull);
    expect(otpErrorText(en, Exception('raw')), isNull);
  });
}
