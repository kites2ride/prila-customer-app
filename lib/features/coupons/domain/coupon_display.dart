import 'package:intl/intl.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Rider-facing wording for a [CouponOffer], built only from the fields the server sent.
/// Nothing here computes a saving: it only labels the admin's own rule.

String _service(AppLocalizations l10n, String type) => switch (type) {
      'bike' => l10n.vehicleBike,
      'auto' => l10n.vehicleAuto,
      'parcel' => l10n.vehicleParcel,
      'logistics' => l10n.vehicleLogistics,
      _ => type,
    };

String couponServiceNames(AppLocalizations l10n, CouponOffer o) =>
    o.serviceTypes.map((t) => _service(l10n, t)).join(', ');

String couponDiscountLabel(AppLocalizations l10n, CouponOffer o) {
  final v = o.discountValue;
  if (v == null) return '';
  return o.discountType == 'percentage' ? l10n.couponPercentOff('$v') : inrExact(v);
}

/// "₹30 off Bike rides" / "50% off Prila Shakthi rides" / "₹20 off your rides".
/// Falls back to the admin's title when the offer has no discount value.
String couponHeadline(AppLocalizations l10n, CouponOffer o) {
  final d = couponDiscountLabel(l10n, o);
  if (d.isEmpty) return o.title;
  final String? scope = o.requiresShakthi
      ? l10n.couponScopeShakthi
      : o.serviceTypes.isNotEmpty
          ? l10n.couponScopeService(couponServiceNames(l10n, o))
          : null;
  return scope == null ? l10n.couponHeadlineAny(d) : l10n.couponHeadline(d, scope);
}

/// Dot-separated facts: "1 left · Up to ₹50 off · Min fare ₹70 · Bike".
String couponMetaLine(AppLocalizations l10n, CouponOffer o) {
  final parts = <String>[
    if (o.remainingTodayUses != null)
      l10n.couponMetaLeftToday('${o.remainingTodayUses}')
    else if (o.remainingUserUses != null)
      l10n.couponMetaLeft('${o.remainingUserUses}'),
    // A flat coupon's cap is its own value: only percentage offers have a meaningful cap.
    if (o.discountType == 'percentage' && (o.maxDiscountPaise ?? 0) > 0)
      l10n.couponMetaUpTo(inrExact(o.maxDiscountPaise)),
    if (o.minFarePaise > 0) l10n.couponMinFareTag(inrExact(o.minFarePaise)),
    if (o.serviceTypes.isNotEmpty && !o.requiresShakthi) couponServiceNames(l10n, o),
  ];
  return parts.join(' · ');
}

String couponDays(AppLocalizations l10n, List<int> days) =>
    ([...days]..sort()).map((d) => l10n.couponWeekday('d$d')).join(', ');

String couponDate(DateTime d, String lang) {
  try {
    return DateFormat('d MMM yyyy', lang).format(d);
  } catch (_) {
    return DateFormat('d MMM yyyy').format(d);
  }
}

/// "Every Wednesday (IST)" or "Use by 14 Dec 2026" ("Every Wed · Use by ..." when both); null = no schedule.
String? couponScheduleLine(AppLocalizations l10n, CouponOffer o, String lang) {
  final parts = <String>[
    if (o.daysOfWeek.isNotEmpty) l10n.couponEveryDay(couponDays(l10n, o.daysOfWeek)),
    if (o.expiresAt != null) l10n.couponUseBy(couponDate(o.expiresAt!, lang)),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Card date line: "Every Wednesday (IST)" and/or "Valid till 14 Dec 2026". Null = nothing to say.
String? couponCardDateLine(AppLocalizations l10n, CouponOffer o, String lang) {
  final parts = <String>[
    if (o.daysOfWeek.isNotEmpty) l10n.couponEveryDay(couponDays(l10n, o.daysOfWeek)),
    if (o.expiresAt != null) l10n.couponValidTill(couponDate(o.expiresAt!, lang)),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

String couponPaymentNames(AppLocalizations l10n, List<String> methods) =>
    methods.map((m) => m == 'upi' ? l10n.upiScanPay : (m == 'cash' ? l10n.cash : m)).join(', ');
