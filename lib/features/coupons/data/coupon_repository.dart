import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';

final couponRepositoryProvider = Provider<CouponRepository>(
  (ref) => CouponRepository(ref.watch(dioProvider)),
);

/// One offer the rider may use today (`GET /coupons/available`). Nothing here is computed in the app:
/// [discountPaise] is the server's saving for the fare it was asked about (null when no fare was sent).
class CouponOffer {
  const CouponOffer({
    required this.code,
    required this.title,
    this.description = '',
    this.minFarePaise = 0,
    this.requiresShakthi = false,
    this.audience = 'all',
    this.applicable = true,
    this.discountPaise,
    this.discountType,
    this.discountValue,
    this.maxDiscountPaise,
    this.expiresAt,
    this.daysOfWeek = const [],
    this.serviceTypes = const [],
    this.citySlugs = const [],
    this.paymentMethods = const [],
    this.remainingUserUses,
    this.remainingTodayUses,
  });

  final String code;
  final String title;
  final String description;
  final int minFarePaise;
  final bool requiresShakthi;

  /// `all` | `new_users` | `students`.
  final String audience;

  /// false = the fare is below [minFarePaise]. Only meaningful when a fare was sent.
  final bool applicable;
  final int? discountPaise;

  /// `flat` | `percentage` and its raw value (percent, or paise for flat). Used only for display labels.
  final String? discountType;
  final int? discountValue;
  final int? maxDiscountPaise;

  /// Last moment the offer works (null = no end date).
  final DateTime? expiresAt;

  /// 0 = Sunday .. 6 = Saturday on the India calendar; empty = every day.
  final List<int> daysOfWeek;

  /// Empty = every service / city / payment method.
  final List<String> serviceTypes;
  final List<String> citySlugs;
  final List<String> paymentMethods;

  /// Uses this rider still has overall / today. null = no such limit.
  final int? remainingUserUses;
  final int? remainingTodayUses;

  static final _codeRe = RegExp(r'^[A-Z0-9_-]{3,24}$');

  /// "  welcome50 " → "WELCOME50"; null when it is not a valid coupon-code shape.
  static String? normalizeCode(Object? raw) {
    if (raw is! String) return null;
    final c = raw.trim().toUpperCase();
    return _codeRe.hasMatch(c) ? c : null;
  }

  static CouponOffer? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final code = normalizeCode(raw['code']);
    if (code == null) return null;
    int? i(Object? v) => v is num ? v.toInt() : null;
    final title = raw['title'];
    final desc = raw['description'];
    final saving = i(raw['discountPaise']);
    List<T> list<T>(Object? v, T? Function(Object?) pick) =>
        v is List ? [for (final e in v) ?pick(e)] : const [];
    final exp = raw['expiresAt'];
    return CouponOffer(
      code: code,
      title: title is String && title.trim().isNotEmpty ? title.trim() : code,
      description: desc is String ? desc.trim() : '',
      minFarePaise: i(raw['minFarePaise']) ?? 0,
      requiresShakthi: raw['requiresShakthi'] == true,
      audience: raw['audience'] is String ? raw['audience'] as String : 'all',
      applicable: raw['applicable'] != false,
      discountPaise: saving != null && saving > 0 ? saving : null,
      discountType: raw['discountType'] is String ? raw['discountType'] as String : null,
      discountValue: i(raw['discountValue']),
      maxDiscountPaise: i(raw['maxDiscountPaise']),
      expiresAt: exp is String ? DateTime.tryParse(exp)?.toLocal() : null,
      daysOfWeek: list<int>(raw['daysOfWeek'], (e) => e is num && e >= 0 && e <= 6 ? e.toInt() : null),
      serviceTypes: list<String>(raw['serviceTypes'], (e) => e is String ? e : null),
      citySlugs: list<String>(raw['citySlugs'], (e) => e is String ? e : null),
      paymentMethods: list<String>(raw['paymentMethods'], (e) => e is String ? e : null),
      remainingUserUses: i(raw['remainingUserUses']),
      remainingTodayUses: i(raw['remainingTodayUses']),
    );
  }
}

/// A code the server accepted for this exact trip (`POST /coupons/validate`).
class CouponQuote {
  const CouponQuote({
    required this.code,
    required this.discountPaise,
    required this.originalFarePaise,
    required this.finalFarePaise,
    this.title = '',
  });

  final String code;
  final String title;
  final int discountPaise;
  final int originalFarePaise;
  final int finalFarePaise;

  /// Null when the answer has no usable code or amounts.
  static CouponQuote? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final code = raw['code'];
    final d = raw['discountPaise'];
    final o = raw['originalFarePaise'];
    final f = raw['finalFarePaise'];
    if (code is! String || code.isEmpty || d is! num || o is! num || f is! num || d <= 0) return null;
    return CouponQuote(
      code: code.toUpperCase(),
      title: raw['title'] is String ? raw['title'] as String : '',
      discountPaise: d.toInt(),
      originalFarePaise: o.toInt(),
      finalFarePaise: f.toInt(),
    );
  }
}

class CouponRepository {
  CouponRepository(this._dio);
  final Dio _dio;

  static String? _slug(String? s) => s == null || s.isEmpty ? null : s;

  /// `GET /coupons/available`: public offers this rider can use right now. Every argument is optional;
  /// with a [farePaise] the server also returns each offer's saving.
  Future<List<CouponOffer>> available({
    String? citySlug,
    String? serviceType,
    String? paymentMethod,
    int? farePaise,
    bool? shakthiRequested,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/coupons/available',
        queryParameters: {
          'citySlug': ?_slug(citySlug),
          'serviceType': ?serviceType,
          'paymentMethod': ?paymentMethod,
          'farePaise': ?farePaise,
          'shakthiRequested': ?(shakthiRequested == true ? true : null),
        },
      );
      final items = res.data?['items'];
      return items is List ? [for (final e in items) ?CouponOffer.tryParse(e)] : const [];
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `POST /coupons/validate`: throws an [AppFailure] whose `code` is a `COUPON_*` / `COUPONS_DISABLED` code
  /// when the server rejects the code for this trip.
  Future<CouponQuote> validate({
    required String code,
    required String serviceType,
    required int farePaise,
    required String paymentMethod,
    String? citySlug,
    bool shakthiRequested = false,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/coupons/validate',
        data: {
          'code': code,
          'citySlug': ?_slug(citySlug),
          'serviceType': serviceType,
          'paymentMethod': paymentMethod,
          'farePaise': farePaise,
          'shakthiRequested': shakthiRequested,
        },
      );
      final q = CouponQuote.tryParse(res.data);
      if (q == null) throw const FormatException('bad coupon response');
      return q;
    } catch (e) {
      throw mapDioError(e);
    }
  }
}
