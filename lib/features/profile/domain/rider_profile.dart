import 'dart:convert';

enum Gender { male, female, other }

/// What the Profile screen knows about the rider. Stored on-device (secure storage) until the
/// backend profile endpoint exists. Every field is optional; missing means "not set", never invented.
class RiderProfile {
  const RiderProfile({
    this.name,
    this.email,
    this.gender,
    this.dob,
    this.emergencyName,
    this.emergencyPhone,
  });

  final String? name;
  final String? email;
  final Gender? gender;
  final DateTime? dob;
  final String? emergencyName;

  /// 10 digits, no country code.
  final String? emergencyPhone;

  static const empty = RiderProfile();

  bool get hasEmergencyContact => emergencyPhone != null;

  static final _emailRe = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );
  static final _phoneRe = RegExp(r'^[6-9]\d{9}$');

  static String? cleanName(Object? raw) {
    if (raw is! String) return null;
    final v = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    return v.length >= 2 && v.length <= 60 ? v : null;
  }

  static String? cleanEmail(Object? raw) {
    if (raw is! String) return null;
    final v = raw.trim();
    return v.length <= 120 && _emailRe.hasMatch(v) ? v : null;
  }

  /// Accepts "98765 43210", "+91 98765 43210" etc. and returns the bare 10 digits, or null.
  static String? cleanPhone(Object? raw) {
    if (raw is! String) return null;
    var d = raw.replaceAll(RegExp(r'[\s\-]'), '');
    if (d.startsWith('+91')) d = d.substring(3);
    return _phoneRe.hasMatch(d) ? d : null;
  }

  /// A birth date must be in the past and make the rider at least 13 and at most 110 years old.
  static DateTime? cleanDob(Object? raw, {DateTime? now}) {
    final DateTime? d = raw is DateTime
        ? raw
        : (raw is String ? DateTime.tryParse(raw) : null);
    if (d == null) return null;
    final n = now ?? DateTime.now();
    final oldest = DateTime(n.year - 110, n.month, n.day);
    final youngest = DateTime(n.year - 13, n.month, n.day);
    if (d.isBefore(oldest) || d.isAfter(youngest)) return null;
    return DateTime(d.year, d.month, d.day);
  }

  RiderProfile copyWith({
    Object? name = _keep,
    Object? email = _keep,
    Object? gender = _keep,
    Object? dob = _keep,
    Object? emergencyName = _keep,
    Object? emergencyPhone = _keep,
  }) {
    return RiderProfile(
      name: identical(name, _keep) ? this.name : name as String?,
      email: identical(email, _keep) ? this.email : email as String?,
      gender: identical(gender, _keep) ? this.gender : gender as Gender?,
      dob: identical(dob, _keep) ? this.dob : dob as DateTime?,
      emergencyName: identical(emergencyName, _keep)
          ? this.emergencyName
          : emergencyName as String?,
      emergencyPhone: identical(emergencyPhone, _keep)
          ? this.emergencyPhone
          : emergencyPhone as String?,
    );
  }

  static const _keep = Object();

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'gender': gender?.name,
    'dob': dob?.toIso8601String(),
    'emergencyName': emergencyName,
    'emergencyPhone': emergencyPhone,
  };

  String encode() => jsonEncode(toJson());

  /// Defensive: corrupt or tampered storage yields an empty profile, never a crash.
  factory RiderProfile.fromJson(Object? raw) {
    if (raw is! Map) return empty;
    final g = raw['gender'];
    final phone = cleanPhone(raw['emergencyPhone']);
    return RiderProfile(
      name: cleanName(raw['name']),
      email: cleanEmail(raw['email']),
      gender: Gender.values.where((e) => e.name == g).firstOrNull,
      dob: cleanDob(raw['dob']),
      emergencyName: phone == null ? null : cleanName(raw['emergencyName']),
      emergencyPhone: phone,
    );
  }

  factory RiderProfile.decode(String? source) {
    if (source == null || source.isEmpty) return empty;
    try {
      return RiderProfile.fromJson(jsonDecode(source));
    } catch (_) {
      return empty;
    }
  }
}
