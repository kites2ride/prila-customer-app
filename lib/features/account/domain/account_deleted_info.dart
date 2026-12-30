/// What the server says after a deletion (`DELETE /rider/account`) or a login into a deleted
/// account (`ACCOUNT_DELETED` from `/auth/otp/verify`, in `error.details`).
class AccountDeletedInfo {
  const AccountDeletedInfo({required this.canRequestRestore, this.supportEmail = ''});

  /// Missing / malformed payload: assume the restore is still possible (the server rejects a second
  /// restore anyway), so a rider is never wrongly told the account is gone for good.
  factory AccountDeletedInfo.fromJson(Map<String, dynamic>? json) {
    final can = json?['canRequestRestore'];
    final limit = json?['restoreLimitReached'];
    return AccountDeletedInfo(
      canRequestRestore: can is bool ? can : limit is! bool || !limit,
      supportEmail: (json?['supportEmail'] as String?)?.trim() ?? '',
    );
  }

  /// False once the one-time restore was used: the account is permanently deleted.
  final bool canRequestRestore;

  /// Support address from the server; empty → the cached support config is used instead.
  final String supportEmail;
}
