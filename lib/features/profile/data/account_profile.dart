import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/core/network/api_client.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';

/// The rider's server-side profile (`GET /rider/me`). The server is the source of truth for gender,
/// date of birth (locked after the first save) and student eligibility. The app never computes
/// eligibility itself, it only mirrors what the server says.
class AccountProfile {
  const AccountProfile({
    this.name,
    this.gender,
    this.dob,
    this.dobLocked = false,
    this.isStudentEligible = false,
    this.profileComplete = false,
    this.studentStatus = 'none',
    this.studentRejectionReason,
    this.studentVerifiedUntil,
    this.referralApply = ReferralApplyState.open,
    this.accountRestoreUsed = false,
  });

  final String? name;

  /// 'female' | 'male' | 'other' | null (not set yet).
  final String? gender;
  final DateTime? dob;
  final bool dobLocked;
  final bool isStudentEligible;
  final bool profileComplete;

  /// 'none' | 'pending' | 'approved' | 'rejected' | 'expired' (server-decided).
  final String studentStatus;
  final String? studentRejectionReason;
  final DateTime? studentVerifiedUntil;
  final ReferralApplyState referralApply;

  /// This phone already used its one-time restore: deleting again is permanent.
  final bool accountRestoreUsed;

  bool get isFemale => gender == 'female';

  factory AccountProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AccountProfile();
    final g = json['gender'];
    final dobRaw = json['dob'];
    DateTime? dob;
    if (dobRaw is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dobRaw)) {
      final p = dobRaw.split('-').map(int.parse).toList();
      dob = DateTime(p[0], p[1], p[2]);
    }
    return AccountProfile(
      referralApply: ReferralApplyState.fromJson(json),
      accountRestoreUsed: json['accountRestoreUsed'] == true,
      name: json['name'] as String?,
      gender: g == 'female' || g == 'male' || g == 'other' ? g as String : null,
      dob: dob,
      dobLocked: json['dobLocked'] == true,
      isStudentEligible: json['isStudentEligible'] == true,
      profileComplete: json['profileComplete'] == true,
      studentStatus: switch (json['studentStatus']) {
        'pending' || 'approved' || 'rejected' || 'expired' => json['studentStatus'] as String,
        _ => 'none',
      },
      studentRejectionReason: json['studentRejectionReason'] as String?,
      studentVerifiedUntil: json['studentVerifiedUntil'] is String
          ? DateTime.tryParse(json['studentVerifiedUntil'] as String)?.toLocal()
          : null,
    );
  }
}

/// Whole years between [dob] and [today] (device calendar). Display hint only: the server decides.
int ageOn(DateTime dob, DateTime today) {
  var age = today.year - dob.year;
  if (today.month < dob.month || (today.month == dob.month && today.day < dob.day)) age -= 1;
  return age;
}

String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

final accountProfileRepositoryProvider = Provider<AccountProfileRepository>(
  (ref) => AccountProfileRepository(ref.watch(dioProvider)),
);

class AccountProfileRepository {
  AccountProfileRepository(this._dio);
  final Dio _dio;

  Future<AccountProfile> fetch() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/rider/me');
      return AccountProfile.fromJson(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }

  /// `PATCH /rider/profile`. DOB is only ever sent once; the server locks it and enforces the age gate.
  /// [referralCode] is only sent by first-time setup, and only when the rider typed one.
  Future<AccountProfile> save({String? name, String? gender, DateTime? dob, String? referralCode}) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/rider/profile',
        data: {
          if (name != null) 'name': name,
          if (gender != null) 'gender': gender,
          if (dob != null) 'dob': _ymd(dob),
          if (referralCode != null) 'referralCode': referralCode,
        },
      );
      return AccountProfile.fromJson(res.data);
    } catch (e) {
      throw mapDioError(e);
    }
  }
}

/// Null while loading or when offline (callers must treat "unknown" as "no Shakti / not student").
final accountProfileProvider = FutureProvider<AccountProfile?>((ref) async {
  try {
    return await ref.read(accountProfileRepositoryProvider).fetch();
  } catch (_) {
    return null;
  }
});
