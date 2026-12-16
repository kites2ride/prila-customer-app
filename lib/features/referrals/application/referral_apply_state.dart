import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/referrals/data/referral_repository.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';

/// The code the rider just applied on this device. Set the moment a submit succeeds so every entry
/// point (Wallet, Profile setup, Refer & Earn) hides at once, before any refetch returns.
final appliedReferralCodeProvider = StateProvider<ReferralApplyState?>((ref) => null);

ReferralApplyState _withLocal(ReferralApplyState server, ReferralApplyState? local) => local ?? server;

/// Wallet entry point: server wallet state, overridden by a code applied locally.
final walletReferralApplyProvider = Provider.autoDispose<ReferralApplyState>((ref) {
  final local = ref.watch(appliedReferralCodeProvider);
  final w = ref.watch(walletSummaryProvider).valueOrNull;
  return _withLocal(w?.referralApply ?? ReferralApplyState.open, local);
});

/// Profile setup entry point.
final setupReferralApplyProvider = Provider.autoDispose<ReferralApplyState>((ref) {
  final local = ref.watch(appliedReferralCodeProvider);
  final p = ref.watch(accountProfileProvider).valueOrNull;
  return _withLocal(p?.referralApply ?? ReferralApplyState.open, local);
});

/// Call after a referral code was accepted: update local state and refresh server-backed providers.
void markReferralApplied(WidgetRef ref, String code) {
  ref.read(appliedReferralCodeProvider.notifier).state = ReferralApplyState(referredByCode: code, canApply: false);
  ref.invalidate(walletSummaryProvider);
  ref.invalidate(referralOverviewProvider);
  ref.invalidate(accountProfileProvider);
}

/// The server said the rider can no longer add a code (already referred / already onboarded).
void markReferralLocked(WidgetRef ref) {
  final cur = ref.read(appliedReferralCodeProvider);
  ref.read(appliedReferralCodeProvider.notifier).state = cur ?? const ReferralApplyState(canApply: false);
  ref.invalidate(walletSummaryProvider);
  ref.invalidate(accountProfileProvider);
}
