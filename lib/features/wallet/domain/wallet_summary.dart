import 'package:customer/features/referrals/domain/referral_overview.dart';

/// What the Wallet / Account screens know about the rider's credits, offers and referral.
///
/// Comes from the planned `GET /rider/wallet` (behind the server `wallet` flag). Every field is
/// optional and parsed defensively: missing data means "nothing to show", never a made-up number.
class PromoOffer {
  const PromoOffer({required this.code, required this.title, this.description = ''});
  final String code;
  final String title;
  final String description;

  static final _codeRe = RegExp(r'^[A-Z0-9_-]{3,20}$');

  /// Normalises a typed or server-sent code ("prila15 " → "PRILA15"); null when it is not a valid shape.
  static String? normalizeCode(Object? raw) {
    if (raw is! String) return null;
    final c = raw.trim().toUpperCase();
    return _codeRe.hasMatch(c) ? c : null;
  }

  static PromoOffer? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final code = normalizeCode(raw['code']);
    if (code == null) return null;
    final title = raw['title'];
    final desc = raw['description'];
    return PromoOffer(
      code: code,
      title: title is String && title.trim().isNotEmpty ? title.trim() : code,
      description: desc is String ? desc.trim() : '',
    );
  }
}

enum CreditKind { referral, cashback, rideDiscount, other }

/// One Prila Credits ledger row (display only). `paise` > 0 = earned, < 0 = used.
class CreditEntry {
  const CreditEntry({required this.id, required this.paise, required this.at, this.kind = CreditKind.other, this.title = '', this.reference = ''});
  final String id;
  final int paise;
  final DateTime at;
  final CreditKind kind;

  /// Server-sent title; empty means the app picks a localized one from [kind] / direction.
  final String title;

  /// Optional ride / referral reference shown under the date.
  final String reference;

  bool get isEarned => paise > 0;

  static CreditKind _kind(Object? raw) => switch (raw is String ? raw.trim().toLowerCase().replaceAll('-', '_') : '') {
        'referral' || 'referral_reward' => CreditKind.referral,
        'cashback' => CreditKind.cashback,
        'ride_discount' || 'ride' || 'redeem' || 'redemption' => CreditKind.rideDiscount,
        _ => CreditKind.other,
      };

  static String _text(Object? v, int max) {
    if (v is! String) return '';
    final t = v.replaceAll(RegExp(r'[\u0000-\u001F]'), ' ').trim();
    return t.length > max ? t.substring(0, max) : t;
  }

  static CreditEntry? tryParse(Object? raw, int index) {
    if (raw is! Map) return null;
    final amt = raw['amountPaise'] ?? raw['paise'];
    final at = raw['createdAt'] ?? raw['at'];
    final when = at is String ? DateTime.tryParse(at)?.toLocal() : null;
    if (amt is! num || amt == 0 || when == null) return null;
    var paise = amt.toInt();
    // `type: used|debit` may come with a positive amount.
    final type = raw['type'] is String ? (raw['type'] as String).toLowerCase() : '';
    if ((type == 'used' || type == 'debit') && paise > 0) paise = -paise;
    return CreditEntry(
      id: raw['id'] is String ? raw['id'] as String : 'e$index',
      paise: paise.clamp(-(1 << 40), 1 << 40),
      at: when,
      kind: _kind(raw['kind']),
      title: _text(raw['title'], 80),
      reference: _text(raw['reference'] ?? raw['ref'], 40),
    );
  }
}

/// Credits that lapse on [date] (earliest upcoming batch).
class CreditExpiry {
  const CreditExpiry({required this.paise, required this.date});
  final int paise;
  final DateTime date;
}

/// How credits are redeemed at checkout; the server may override the 10% / ₹30 defaults.
class CreditRules {
  const CreditRules({this.percent = 10, this.maxPaise = 3000});
  final int percent;
  final int maxPaise;

  static CreditRules parse(Object? raw) {
    if (raw is! Map) return const CreditRules();
    final p = raw['percent'] ?? raw['maxPercent'];
    final m = raw['maxPaise'] ?? raw['capPaise'];
    return CreditRules(
      percent: p is num && p > 0 && p <= 100 ? p.toInt() : 10,
      maxPaise: m is num && m > 0 ? m.toInt() : 3000,
    );
  }
}

class WalletSummary {
  const WalletSummary({
    this.credits = const [],
    this.creditExpiry,
    this.creditRules = const CreditRules(),
    this.creditsPaise = 0,
    this.promos = const [],
    this.referralCode,
    this.referralRewardPaise,
    this.riderName,
    this.riderRating,
    this.memberSince,
    this.referralApply = ReferralApplyState.open,
  });

  /// Prila Credits balance in paise (display only — the server owns money).
  final int creditsPaise;

  /// Credit ledger, newest first. Empty until the server exposes it (`creditLedger`).
  final List<CreditEntry> credits;
  final CreditExpiry? creditExpiry;
  final CreditRules creditRules;
  final List<PromoOffer> promos;
  final String? referralCode;
  final int? referralRewardPaise;
  final String? riderName;
  final double? riderRating;

  /// When the rider joined (server `rider.createdAt`); null when the server does not say.
  final DateTime? memberSince;

  /// Whether the rider may still add a referral code (server `referredByCode` / `canApplyReferral`).
  final ReferralApplyState referralApply;

  static const empty = WalletSummary();

  factory WalletSummary.fromJson(Map<String, dynamic> j) {
    final referral = j['referral'] is Map ? (j['referral'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final rider = j['rider'] is Map ? (j['rider'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final name = rider['name'];
    final rating = rider['rating'];
    final reward = referral['rewardPaise'];
    final created = rider['createdAt'] is String ? DateTime.tryParse(rider['createdAt'] as String)?.toLocal() : null;
    final expRaw = j['creditExpiry'];
    CreditExpiry? expiry;
    if (expRaw is Map && expRaw['paise'] is num && expRaw['at'] is String) {
      final d = DateTime.tryParse(expRaw['at'] as String)?.toLocal();
      final pz = (expRaw['paise'] as num).toInt();
      if (d != null && pz > 0 && d.isAfter(DateTime.now())) expiry = CreditExpiry(paise: pz, date: d);
    }
    final ledger = <CreditEntry>[];
    final rawLedger = j['creditLedger'] is List ? j['creditLedger'] as List : const [];
    for (var i = 0; i < rawLedger.length && ledger.length < 100; i++) {
      final e = CreditEntry.tryParse(rawLedger[i], i);
      if (e != null) ledger.add(e);
    }
    ledger.sort((a, b) => b.at.compareTo(a.at));
    return WalletSummary(
      credits: ledger,
      creditExpiry: expiry,
      creditRules: CreditRules.parse(j['creditRules']),
      referralApply: ReferralApplyState.fromJson(j),
      creditsPaise: (j['creditsPaise'] is num ? (j['creditsPaise'] as num).toInt() : 0).clamp(0, 1 << 40),
      promos: (j['promos'] is List ? j['promos'] as List : const []).map(PromoOffer.tryParse).whereType<PromoOffer>().take(20).toList(),
      referralCode: PromoOffer.normalizeCode(referral['code']),
      referralRewardPaise: reward is num && reward > 0 ? reward.toInt() : null,
      riderName: name is String && name.trim().isNotEmpty ? name.trim() : null,
      riderRating: rating is num && rating > 0 && rating <= 5 ? rating.toDouble() : null,
      memberSince: created != null && created.isBefore(DateTime.now().add(const Duration(days: 1))) && created.year >= 2020 ? created : null,
    );
  }
}
