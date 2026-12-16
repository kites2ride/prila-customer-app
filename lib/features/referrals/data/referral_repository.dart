import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';

final referralRepositoryProvider = Provider<ReferralRepository>((ref) => ReferralRepository(ref.watch(dioProvider)));

class ReferralRepository {
  ReferralRepository(this._dio);
  final Dio _dio;

  /// Last config the server gave us this session; shown when a later load fails.
  ReferralConfig _lastGood = ReferralConfig.fallback;

  /// `GET /rider/referrals/me`.
  Future<ReferralOverview> fetch() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/rider/referrals/me');
      return ReferralOverview.fromJson(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `GET /public/referral-config` (unauthenticated). Never throws: offline or malformed responses
  /// fall back to the last good config (or [ReferralConfig.fallback]) so the screen always has rules to show.
  Future<ReferralConfig> getReferralConfig() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/public/referral-config');
      final cfg = ReferralConfig.fromJson(res.data);
      if (res.data != null) _lastGood = cfg;
      return cfg;
    } catch (_) {
      return _lastGood;
    }
  }

  /// `POST /rider/referrals/generate` (idempotent: returns the existing code if there is one).
  Future<ReferralOverview> generate() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>('/rider/referrals/generate');
      return ReferralOverview.fromJson(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `POST /rider/referrals/apply { referralCode }`. Rejections (`INVALID_REFERRAL_CODE`,
  /// `SELF_REFERRAL`, `ALREADY_ONBOARDED`) surface as a typed `AppFailure` carrying that code.
  Future<void> apply(String referralCode) async {
    try {
      await _dio.post<Map<String, dynamic>>('/rider/referrals/apply', data: {'referralCode': referralCode});
    } catch (e) {
      throw mapDioError(e);
    }
  }
}

/// The rider's referral overview. Auto-disposed so the page always shows fresh progress.
final referralOverviewProvider = FutureProvider.autoDispose<ReferralOverview>(
  (ref) => ref.watch(referralRepositoryProvider).fetch(),
);

/// Referral rules shown in copy. Auto-disposed so opening the page re-checks (server caches 5 min).
final referralConfigProvider = FutureProvider.autoDispose<ReferralConfig>(
  (ref) => ref.watch(referralRepositoryProvider).getReferralConfig(),
);
