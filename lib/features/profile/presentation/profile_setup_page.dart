import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/storage/secure_store.dart';
import 'package:customer/features/account/application/rider_logout.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/success_check.dart';
import 'package:customer/features/profile/application/profile_controller.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';
import 'package:customer/features/referrals/application/referral_apply_state.dart';
import 'package:customer/features/referrals/domain/referral_overview.dart';
import 'package:customer/features/referrals/presentation/referral_code_entry.dart';
import 'package:customer/features/student/application/student_prompt.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Post-OTP profile setup, one screen: name, gender, date of birth. Shown only to a new rider.
/// The server enforces the age gate and locks the date of birth; this screen just mirrors it.
class ProfileSetupPage extends ConsumerStatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  ConsumerState<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends ConsumerState<ProfileSetupPage> {
  final _name = TextEditingController();
  final _referral = TextEditingController();
  String? _referralError;
  String? _gender; // female | male | other
  DateTime? _dob;
  var _saving = false;
  var _done = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _referral.dispose();
    super.dispose();
  }

  Future<void> _pickDob(int minAge) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(now.year - 100, now.month, now.day),
      lastDate: now,
      helpText: AppLocalizations.of(context).selectDob,
    );
    if (picked != null)
      setState(() => _dob = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
      _referralError = null;
    });
    try {
      final name = RiderProfile.cleanName(_name.text);
      final canApplyReferral = ref.read(setupReferralApplyProvider).canApply;
      final referralCode = canApplyReferral ? normalizeReferralCode(_referral.text) : '';
      final saved = await ref
          .read(accountProfileRepositoryProvider)
          .save(
            name: name,
            gender: _gender,
            dob: _dob,
            referralCode: referralCode.isEmpty ? null : referralCode,
          );
      // Keep the on-device profile (name / gender / dob shown elsewhere) in step with the server.
      await ref
          .read(riderProfileProvider.notifier)
          .update(
            (p) => p.copyWith(
              name: name,
              gender: Gender.values.where((g) => g.name == _gender).firstOrNull,
              dob: _dob,
            ),
          );
      ref.invalidate(accountProfileProvider);
      if (referralCode.isNotEmpty) markReferralApplied(ref, referralCode);
      await ref
          .read(secureStoreProvider)
          .write(
            SecureStore.profileCompletedKey,
            saved.profileComplete ? '1' : '0',
          );
      if (saved.profileComplete && mounted) {
        setState(() => _done = true);
        // Let the tick finish (about 0.6 s), then continue.
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        if (mounted) context.go(await _nextRoute(saved));
      }
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (e is AppFailure && referralRejectionFromCode(e.code) != null) {
        // Inline under the referral input; everything else the rider typed stays.
        setState(() => _referralError = referralErrorText(l10n, e));
      } else {
        setState(() => _error = e is AppFailure ? e.message : l10n.errorGeneric);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Student Perks showcase once (offers on, young enough, not pending/approved, not seen), else Home.
  Future<String> _nextRoute(AccountProfile saved) async {
    final cfg = ref.read(bootstrapProvider).valueOrNull;
    final seen = await ref.read(secureStoreProvider).read(SecureStore.studentShowcaseSeenKey) == '1';
    final show = cfg != null &&
        shouldShowStudentShowcase(
          enabled: cfg.studentOffersEnabled,
          maxAge: cfg.studentPromptMaxAge,
          dob: _dob,
          studentStatus: saved.studentStatus,
          seen: seen,
          now: DateTime.now(),
        );
    return show ? '/student-perks' : '/home';
  }

  /// Wrong number? Sign out cleanly and start again from login.
  Future<void> _logout() async {
    // Same guarded sign-out as Settings: never while a ride is live, or when that can't be checked.
    final result = await ref.read(riderLogoutFlowProvider).run();
    if (result != RiderLogoutResult.signedOut) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result == RiderLogoutResult.checkFailed ? l10n.logoutCheckFailed : l10n.logoutBlockedActiveRide,
            ),
          ),
        );
      }
      return;
    }
    ref.invalidate(accountProfileProvider);
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final cfg = ref.watch(bootstrapProvider).valueOrNull;
    final minAge = cfg?.minSignupAge ?? 17;
    final lang = Localizations.localeOf(context).languageCode;

    final age = _dob == null ? null : ageOn(_dob!, DateTime.now());
    final underage = age != null && age < minAge;
    final ready =
        RiderProfile.cleanName(_name.text) != null &&
        _gender != null &&
        _dob != null &&
        !underage;

    final genders = <(String, String)>[
      ('female', l10n.genderFemale),
      ('male', l10n.genderMale),
      ('other', l10n.genderOther),
    ];

    String dobText() {
      if (_dob == null) return l10n.dobPlaceholder;
      try {
        return DateFormat('dd / MM / yyyy', lang).format(_dob!);
      } catch (_) {
        return DateFormat('dd / MM / yyyy').format(_dob!);
      }
    }

    if (_done) {
      return Scaffold(
        backgroundColor: c.bgPrimary,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SuccessCheck(size: 84),
              const SizedBox(height: PrilaSpace.lg),
              Text(l10n.welcomeAboard, style: text.titleLarge),
            ],
          ),
        ),
      );
    }

    // Back must never leave Basic Details for Home; "Log out" is the only way out.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: c.bgPrimary,
        body: PrilaFormLayout(
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrilaButton(
                label: l10n.continueCta,
                onPressed: ready && !_saving ? _submit : null,
                loading: _saving,
              ),
              TextButton(
                onPressed: _saving ? null : _logout,
                child: Text(
                  l10n.profileChangeNumber,
                  style: text.bodyMedium?.copyWith(color: c.textSecondary),
                ),
              ),
            ],
          ),
          children: [
            const SizedBox(height: PrilaSpace.lg),
            Text(l10n.profileSetupTitle, style: text.headlineSmall),
            const SizedBox(height: PrilaSpace.sm),
            Text(
              l10n.profileSetupSubtitle,
              style: text.bodyMedium?.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: PrilaSpace.xxl),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              decoration: InputDecoration(labelText: l10n.fullNameLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: PrilaSpace.xl),
            Text(l10n.profileGender, style: text.titleSmall),
            const SizedBox(height: PrilaSpace.sm),
            Wrap(
              spacing: PrilaSpace.sm,
              children: [
                for (final (value, label) in genders)
                  ChoiceChip(
                    label: Text(label),
                    selected: _gender == value,
                    showCheckmark: false,
                    elevation: 0,
                    pressElevation: 0,
                    onSelected: (_) => setState(() => _gender = value),
                  ),
              ],
            ),
            const SizedBox(height: PrilaSpace.xs + 2),
            Text(
              l10n.genderShaktiHelper,
              style: text.bodySmall?.copyWith(color: c.textMuted),
            ),
            const SizedBox(height: PrilaSpace.xl),
            Text(l10n.profileDob, style: text.titleSmall),
            const SizedBox(height: PrilaSpace.sm),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickDob(minAge),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: PrilaSpace.lg,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: c.bgSecondary,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: underage ? c.dropRed : c.borderDefault,
                  ),
                ),
                child: Text(
                  dobText(),
                  style: text.bodyLarge?.copyWith(
                    color: _dob == null ? c.textMuted : c.textPrimary,
                  ),
                ),
              ),
            ),
            // Only the under-age notice shows here; no "17+ required" or "cannot be changed" helper text.
            if (underage) ...[
              const SizedBox(height: PrilaSpace.xs + 2),
              Text(
                l10n.dobUnderage('$minAge'),
                style: text.bodySmall?.copyWith(
                  color: c.dropRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: PrilaSpace.lg),
            if (ref.watch(setupReferralApplyProvider).canApply)
              ReferralCodeEntry(
                controller: _referral,
                errorText: _referralError,
                enabled: !_saving,
                onChanged: () {
                  if (_referralError != null) setState(() => _referralError = null);
                },
              ),
            if (_error != null) ...[
              const SizedBox(height: PrilaSpace.md),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
