import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/ads/domain/ad_banner.dart';

final adsRepositoryProvider = Provider<AdsRepository>((ref) => AdsRepository(ref.watch(dioProvider)));

/// Ads must never slow a booking down: 3 s ceiling, 60 s in-memory cache per slot + district + language
/// (failures are cached as "no ads" for the same minute, so a bad network is not retried on every rebuild).
class AdsRepository {
  AdsRepository(this._dio, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const timeout = Duration(seconds: 3);
  static const cacheTtl = Duration(seconds: 60);

  final Dio _dio;
  final DateTime Function() _now;
  final Map<String, ({DateTime at, List<AdBanner> ads})> _cache = {};

  /// Active ads for [slot], highest priority first. Never throws: any failure returns an empty list.
  Future<List<AdBanner>> fetchActive(AdSlot slot, {String? district, String lang = 'en'}) async {
    final d = district?.trim().toLowerCase() ?? '';
    final key = '${slot.wire}|$d|$lang';
    final hit = _cache[key];
    if (hit != null && _now().difference(hit.at) < cacheTtl) return hit.ads;
    var ads = const <AdBanner>[];
    try {
      final res = await _dio
          .get<Object?>(
            '/ads/active',
            queryParameters: {'slot': slot.wire, if (d.isNotEmpty) 'district': d, 'lang': lang},
            options: Options(sendTimeout: timeout, receiveTimeout: timeout),
          )
          .timeout(timeout);
      final data = res.data;
      if (data is List) ads = data.map(AdBanner.tryParse).whereType<AdBanner>().toList();
    } catch (_) {
      // silent: no ad is the correct fallback
    }
    _cache[key] = (at: _now(), ads: ads);
    return ads;
  }

  /// Fire-and-forget: a failed beacon must never surface anywhere.
  void trackImpression(String adId) => _beacon(adId, 'impression');
  void trackClick(String adId) => _beacon(adId, 'click');

  void _beacon(String adId, String kind) {
    _dio
        .post<Object?>('/ads/${Uri.encodeComponent(adId)}/$kind', options: Options(sendTimeout: timeout, receiveTimeout: timeout))
        .timeout(timeout)
        .then<void>((_) {}, onError: (Object _) {});
  }
}
