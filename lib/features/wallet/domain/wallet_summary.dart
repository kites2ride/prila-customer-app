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

class WalletSummary {
  const WalletSummary({
    this.creditsPaise = 0,
    this.promos = const [],
    this.referralCode,
    this.referralRewardPaise,
    this.riderName,
    this.riderRating,
    this.memberSince,
  });

  /// Prila Credits balance in paise (display only — the server owns money).
  final int creditsPaise;
  final List<PromoOffer> promos;
  final String? referralCode;
  final int? referralRewardPaise;
  final String? riderName;
  final double? riderRating;

  /// When the rider joined (server `rider.createdAt`); null when the server does not say.
  final DateTime? memberSince;

  static const empty = WalletSummary();

  factory WalletSummary.fromJson(Map<String, dynamic> j) {
    final referral = j['referral'] is Map ? (j['referral'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final rider = j['rider'] is Map ? (j['rider'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final name = rider['name'];
    final rating = rider['rating'];
    final reward = referral['rewardPaise'];
    final created = rider['createdAt'] is String ? DateTime.tryParse(rider['createdAt'] as String)?.toLocal() : null;
    return WalletSummary(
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
