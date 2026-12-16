/// Rider referral state from `GET /rider/referrals/me` (and `POST /rider/referrals/generate`).
/// Parsed defensively: anything missing means "nothing to show", never a made-up number.
/// For riders the reward is a private ride coupon for both people, so [ReferralStats.earnedPaise]
/// is the rupee value of coupons earned, not cash.
enum ReferralStatus { pending, qualified, credited, rejected }

class ReferralEntry {
  const ReferralEntry({this.name, required this.status, required this.completedTrips, required this.requiredTrips});

  final String? name;
  final ReferralStatus status;
  final int completedTrips;
  final int requiredTrips;

  static ReferralEntry? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final status = switch (raw['status']) {
      'PENDING' => ReferralStatus.pending,
      'QUALIFIED' => ReferralStatus.qualified,
      'CREDITED' => ReferralStatus.credited,
      'REJECTED' => ReferralStatus.rejected,
      _ => null,
    };
    if (status == null) return null;
    final name = raw['name'];
    final required = _nonNegInt(raw['requiredTrips']);
    final done = _nonNegInt(raw['completedTripsCount']);
    return ReferralEntry(
      name: name is String && name.trim().isNotEmpty ? name.trim() : null,
      status: status,
      completedTrips: required > 0 && done > required ? required : done,
      requiredTrips: required,
    );
  }
}

class ReferralStats {
  const ReferralStats({this.totalInvited = 0, this.pendingCount = 0, this.qualifiedCount = 0, this.totalEarnedPaise = 0});

  final int totalInvited;
  final int pendingCount;
  final int qualifiedCount;
  final int totalEarnedPaise;

  factory ReferralStats.fromJson(Object? raw) {
    if (raw is! Map) return const ReferralStats();
    return ReferralStats(
      totalInvited: _nonNegInt(raw['totalInvited']),
      pendingCount: _nonNegInt(raw['pendingCount']),
      qualifiedCount: _nonNegInt(raw['qualifiedCount']),
      totalEarnedPaise: _nonNegInt(raw['totalEarnedPaise']),
    );
  }
}

/// Whether this rider may still enter someone else's referral code, from `referredByCode` and
/// `canApplyReferral` (profile, wallet and referral endpoints; top level or under `referral`).
/// Defensive: a code already on file always means "cannot apply"; otherwise a missing flag means "can".
class ReferralApplyState {
  const ReferralApplyState({this.referredByCode, this.canApply = true});

  static const open = ReferralApplyState();

  final String? referredByCode;
  final bool canApply;

  factory ReferralApplyState.fromJson(Map? j) {
    if (j == null) return open;
    final nested = j['referral'] is Map ? j['referral'] as Map : const {};
    Object? pick(String k) => j[k] ?? nested[k];
    final code = _str(pick('referredByCode'))?.toUpperCase();
    final flag = pick('canApplyReferral');
    return ReferralApplyState(referredByCode: code, canApply: code != null ? false : (flag is bool ? flag : true));
  }
}

class ReferralOverview {
  const ReferralOverview({
    this.apply = ReferralApplyState.open,
    this.code,
    this.shareUrl,
    this.shareMessageEn,
    this.shareMessageTe,
    this.requiredTrips = 0,
    this.rewardPaise = 0,
    this.stats = const ReferralStats(),
    this.referrals = const [],
  });

  static const empty = ReferralOverview();

  final ReferralApplyState apply;
  final String? code;
  final String? shareUrl;
  final String? shareMessageEn;
  final String? shareMessageTe;
  final int requiredTrips;
  final int rewardPaise;
  final ReferralStats stats;
  final List<ReferralEntry> referrals;

  bool get hasCode => code != null;

  /// The server's ready-made message (it contains the code and the download link), verbatim.
  /// Telugu when the app language is Telugu and the server sent one, else English.
  String? shareMessage(String languageCode) {
    final te = shareMessageTe;
    if (languageCode == 'te' && te != null) return te;
    return shareMessageEn ?? te;
  }

  factory ReferralOverview.fromJson(Map<String, dynamic>? j) {
    if (j == null) return empty;
    final list = j['referrals'];
    return ReferralOverview(
      apply: ReferralApplyState.fromJson(j),
      code: _str(j['referralCode'])?.toUpperCase(),
      shareUrl: _str(j['shareUrl']),
      shareMessageEn: _str(j['shareMessageEn']),
      shareMessageTe: _str(j['shareMessageTe']),
      requiredTrips: _nonNegInt(j['requiredTrips']),
      rewardPaise: _nonNegInt(j['rewardPaise']),
      stats: ReferralStats.fromJson(j['stats']),
      referrals: list is List ? list.map(ReferralEntry.tryParse).whereType<ReferralEntry>().toList() : const [],
    );
  }
}

String? _str(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;

int _nonNegInt(Object? v) => v is num && v > 0 ? v.toInt() : 0;

/// What the server said no to when a referral code was submitted (typed from the envelope error code).
enum ReferralRejection { invalid, self, alreadyOnboarded, alreadyReferred, disabled }

ReferralRejection? referralRejectionFromCode(String? code) => switch (code) {
      'INVALID_REFERRAL_CODE' => ReferralRejection.invalid,
      'SELF_REFERRAL' => ReferralRejection.self,
      'ALREADY_ONBOARDED' => ReferralRejection.alreadyOnboarded,
      'ALREADY_REFERRED' => ReferralRejection.alreadyReferred,
      'REFERRALS_DISABLED' => ReferralRejection.disabled,
      _ => null,
    };

/// Normalises typed input: upper case, no spaces, A-Z0-9 only, at most [referralCodeMaxLength].
const referralCodeMaxLength = 12;

String normalizeReferralCode(String raw) {
  final s = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  return s.length > referralCodeMaxLength ? s.substring(0, referralCodeMaxLength) : s;
}

/// Public referral rules from `GET /public/referral-config`. Amounts are in rupees. The server owns
/// the rules; the app only shows them. [fallback] is used when the config cannot be loaded.
class ReferralConfig {
  const ReferralConfig({
    this.enabled = true,
    this.riderRequiredTrips = 1,
    this.riderRewardAmount = 30,
    this.pilotRequiredTrips = 10,
    this.pilotRewardAmount = 100,
  });

  static const fallback = ReferralConfig();

  final bool enabled;
  final int riderRequiredTrips;
  final num riderRewardAmount;
  final int pilotRequiredTrips;
  final num pilotRewardAmount;

  /// Whole rupees print without decimals ("30"), fractional ones keep them ("37.5").
  String get riderRewardAmountText =>
      riderRewardAmount == riderRewardAmount.roundToDouble() ? riderRewardAmount.round().toString() : riderRewardAmount.toString();

  /// Anything missing or malformed takes the safe default, so a partial response never blanks the page.
  factory ReferralConfig.fromJson(Map? j) {
    if (j == null) return fallback;
    const d = ReferralConfig();
    int posInt(Object? v, int def) => v is num && v.isFinite && v >= 1 ? v.round() : def;
    num amount(Object? v, num def) => v is num && v.isFinite && v >= 0 ? v : def;
    final en = j['enabled'];
    return ReferralConfig(
      enabled: en is bool ? en : d.enabled,
      riderRequiredTrips: posInt(j['riderRequiredTrips'], d.riderRequiredTrips),
      riderRewardAmount: amount(j['riderRewardAmount'], d.riderRewardAmount),
      pilotRequiredTrips: posInt(j['pilotRequiredTrips'], d.pilotRequiredTrips),
      pilotRewardAmount: amount(j['pilotRewardAmount'], d.pilotRewardAmount),
    );
  }
}
