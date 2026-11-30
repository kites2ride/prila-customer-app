import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/support/call_support.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/profile/application/profile_controller.dart';
import 'package:customer/features/profile/domain/rider_profile.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/features/profile/application/member_since.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Profile: the rider's details as a clean list. Name, email, gender, date of birth and the emergency
/// contact are editable (saved on this device); phone and member-since are read-only.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final profile = ref.watch(riderProfileProvider);
    final acct = ref.watch(accountProfileProvider).valueOrNull;
    final summary = ref.watch(walletSummaryProvider).valueOrNull;
    final phone = ref.watch(riderPhoneProvider).valueOrNull;
    final lang = Localizations.localeOf(context).languageCode;

    String? fmtDate(DateTime? d, String pattern) {
      if (d == null) return null;
      try {
        return DateFormat(pattern, lang).format(d);
      } catch (_) {
        return DateFormat(pattern).format(d);
      }
    }

    String genderLabel(Gender g) => switch (g) {
      Gender.male => l10n.genderMale,
      Gender.female => l10n.genderFemale,
      Gender.other => l10n.genderOther,
    };

    final name = profile.name ?? summary?.riderName;
    final phoneShown = _formatPhone(phone);
    // The day the account was created (server), e.g. "25 November 2026".
    final memberSince = fmtDate(
      ref.watch(memberSinceProvider).valueOrNull ?? summary?.memberSince,
      'd MMMM yyyy',
    );

    final rows = <Widget>[
      _FieldRow(
        icon: LucideIcons.user,
        label: l10n.profileName,
        value: name ?? l10n.notSet,
        onTap: () => _showTextSheet(
          context,
          title: l10n.editName,
          hint: l10n.profileNameHint,
          error: l10n.nameInvalid,
          initial: name ?? '',
          keyboard: TextInputType.name,
          capitalization: TextCapitalization.words,
          clean: RiderProfile.cleanName,
          onSave: (v) => ref
              .read(riderProfileProvider.notifier)
              .update((p) => p.copyWith(name: v)),
        ),
      ),
      _FieldRow(
        icon: LucideIcons.phone,
        label: l10n.profilePhone,
        value: phoneShown ?? l10n.notSet,
        tabular: true,
      ),
      _FieldRow(
        icon: LucideIcons.mail,
        label: l10n.profileEmail,
        value: profile.email ?? l10n.addEmail,
        valueMuted: profile.email != null,
        valueWarn: false,
        onTap: () => _showTextSheet(
          context,
          title: l10n.editEmail,
          hint: l10n.emailHint,
          error: l10n.emailInvalid,
          initial: profile.email ?? '',
          keyboard: TextInputType.emailAddress,
          capitalization: TextCapitalization.none,
          clean: RiderProfile.cleanEmail,
          onSave: (v) => ref
              .read(riderProfileProvider.notifier)
              .update((p) => p.copyWith(email: v)),
        ),
      ),
      _FieldRow(
        icon: LucideIcons.userCheck,
        label: l10n.profileGender,
        value: (acct?.gender ?? profile.gender?.name) != null
            ? genderLabel(
                Gender.values.firstWhere(
                  (g) => g.name == (acct?.gender ?? profile.gender?.name),
                ),
              )
            : l10n.addGender,
        // Once chosen, gender is read-only.
        onTap: (acct?.gender ?? profile.gender?.name) != null
            ? null
            : () => _showGenderSheet(context, ref),
      ),
      _FieldRow(
        icon: LucideIcons.calendar,
        label: l10n.profileDob,
        value: fmtDate(acct?.dob ?? profile.dob, 'd MMMM yyyy') ?? l10n.fieldRequired,
        valueWarn: (acct?.dob ?? profile.dob) == null,
        // Locked after the first save (server enforced). Pre-update riders can set it once.
        trailing: acct?.dobLocked == true
            ? Icon(LucideIcons.lock, size: 16, color: c.textMuted)
            : null,
        onTap: acct?.dobLocked == true
            ? () => ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.dobLockedRow)))
            : () => _pickDob(context, ref, acct?.dob ?? profile.dob),
      ),
      _FieldRow(
        icon: LucideIcons.award,
        label: l10n.profileMemberSince,
        value: memberSince ?? l10n.notSet,
      ),
      _FieldRow(
        icon: LucideIcons.siren,
        label: l10n.profileEmergency,
        value: profile.hasEmergencyContact
            ? '${profile.emergencyName ?? ''}${profile.emergencyName == null ? '' : ' · '}+91 ${profile.emergencyPhone}'
            : l10n.fieldRequired,
        valueWarn: !profile.hasEmergencyContact,
        tabular: profile.hasEmergencyContact,
        trailing: Text(
          profile.hasEmergencyContact ? l10n.edit : l10n.add,
          style: text.titleSmall?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: c.brandAccent,
          ),
        ),
        onTap: () => _showEmergencySheet(context, ref, profile),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: c.bgPrimary,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, PrilaSpace.lg, 8),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go('/home'),
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: 24,
                        color: c.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.profileTitle,
                        style: text.headlineMedium,
                      ),
                    ),
                    _HelpPill(
                      label: l10n.helpTitle,
                      onTap: () => callSupport(context, ref),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    PrilaSpace.lg,
                    0,
                    PrilaSpace.lg,
                    PrilaSpace.xxxl + MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    PrilaMaxWidth(
                      child: Column(
                        children: [
                          for (var i = 0; i < rows.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: c.dividerSoft,
                              ),
                            rows[i],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String? _formatPhone(String? p) {
    final v = p?.trim();
    if (v == null || v.isEmpty) return null;
    return RegExp(r'^\d{10}$').hasMatch(v) ? '+91 $v' : v;
  }
}

class _HelpPill extends StatelessWidget {
  const _HelpPill({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: c.bgPrimary,
        shape: StadiumBorder(side: BorderSide(color: c.borderDefault)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 38,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.circleHelp, size: 18, color: c.textPrimary),
                  const SizedBox(width: 6),
                  Text(label, style: text.labelMedium),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.trailing,
    this.valueWarn = false,
    this.valueMuted = true,
    this.tabular = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  /// Replaces the default chevron (shown only when the row is tappable).
  final Widget? trailing;
  final bool valueWarn;
  final bool valueMuted;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final valueStyle = text.bodyMedium?.copyWith(
      fontSize: 14,
      fontWeight: valueWarn ? FontWeight.w500 : FontWeight.w400,
      color: valueWarn
          ? c.requiredAmber
          : (valueMuted ? c.textMuted : c.textPrimary),
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
    final end =
        trailing ??
        (onTap != null
            ? Icon(LucideIcons.chevronRight, size: 20, color: c.textPrimary)
            : null);
    return Semantics(
      button: onTap != null,
      label: '$label, $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: c.textSecondary),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: text.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                  ],
                ),
              ),
              if (end != null) ...[const SizedBox(width: PrilaSpace.sm), end],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sheets ──────────────────────────────────────────────────────────────

/// White sheet (theme supplies corners + handle) that lifts above the keyboard.
Future<void> _sheet(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            PrilaSpace.lg,
            0,
            PrilaSpace.lg,
            PrilaSpace.xl,
          ),
          child: builder(ctx),
        ),
      ),
    );

Future<void> _showTextSheet(
  BuildContext context, {
  required String title,
  required String hint,
  required String error,
  required String initial,
  required TextInputType keyboard,
  required TextCapitalization capitalization,
  required String? Function(Object?) clean,
  required Future<void> Function(String value) onSave,
}) {
  return _sheet(
    context,
    (_) => _TextSheet(
      title: title,
      hint: hint,
      error: error,
      initial: initial,
      keyboard: keyboard,
      capitalization: capitalization,
      clean: clean,
      onSave: onSave,
    ),
  );
}

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.hint,
    required this.error,
    required this.initial,
    required this.keyboard,
    required this.capitalization,
    required this.clean,
    required this.onSave,
  });
  final String title;
  final String hint;
  final String error;
  final String initial;
  final TextInputType keyboard;
  final TextCapitalization capitalization;
  final String? Function(Object?) clean;
  final Future<void> Function(String value) onSave;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  late final _ctrl = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = widget.clean(_ctrl.text);
    if (v == null) {
      setState(() => _error = widget.error);
      return;
    }
    await widget.onSave(v);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: PrilaSpace.lg),
        TextField(
          controller: _ctrl,
          autofocus: true,
          keyboardType: widget.keyboard,
          textCapitalization: widget.capitalization,
          textInputAction: TextInputAction.done,
          maxLength: 120,
          autocorrect: false,
          enableSuggestions: widget.keyboard != TextInputType.emailAddress,
          buildCounter: (
            _, {
            required currentLength,
            required isFocused,
            maxLength,
          }) => null,
          onChanged: (_) =>
              _error == null ? null : setState(() => _error = null),
          onSubmitted: (_) => _save(),
          style: Theme.of(context).textTheme.titleSmall,
          decoration: InputDecoration(hintText: widget.hint, errorText: _error),
        ),
        const SizedBox(height: PrilaSpace.lg),
        PrilaButton(label: l10n.save, onPressed: _save),
      ],
    );
  }
}

Future<void> _showGenderSheet(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final options = <(Gender, String)>[
    (Gender.male, l10n.genderMale),
    (Gender.female, l10n.genderFemale),
    (Gender.other, l10n.genderOther),
  ];
  return _sheet(
    context,
    (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.selectGender, style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: PrilaSpace.sm),
        for (final (g, label) in options)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label, style: Theme.of(ctx).textTheme.titleSmall),
            trailing: Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: ctx.prilaColors.textMuted,
            ),
            onTap: () async {
              try {
                await ref.read(accountProfileRepositoryProvider).save(gender: g.name);
                ref.invalidate(accountProfileProvider);
              } catch (_) {
                // offline: still keep it on this device; the server copy is set on the next save
              }
              await ref
                  .read(riderProfileProvider.notifier)
                  .update((p) => p.copyWith(gender: g));
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          ),
      ],
    ),
  );
}

Future<void> _pickDob(
  BuildContext context,
  WidgetRef ref,
  DateTime? current,
) async {
  final l10n = AppLocalizations.of(context);
  final c = context.prilaColors;
  final now = DateTime.now();
  final minAge = ref.read(bootstrapProvider).valueOrNull?.minSignupAge ?? 17;
  final last = DateTime(now.year - minAge, now.month, now.day);
  final first = DateTime(now.year - 110, now.month, now.day);
  var initial = current ?? DateTime(now.year - 25, now.month, now.day);
  if (initial.isAfter(last)) initial = last;
  final picked = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: first,
    lastDate: last,
    helpText: l10n.selectDob,
    builder: (ctx, child) {
      final theme = Theme.of(ctx);
      return Theme(
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(primary: c.brandAccent),
        ),
        child: child ?? const SizedBox.shrink(),
      );
    },
  );
  if (picked == null) return;
  final dob = DateTime(picked.year, picked.month, picked.day);
  try {
    await ref.read(accountProfileRepositoryProvider).save(dob: dob);
    ref.invalidate(accountProfileProvider);
  } catch (e) {
    // The server owns the age gate and the lock: show its message, store nothing locally.
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is AppFailure ? e.message : l10n.errorGeneric)),
      );
    }
    return;
  }
  await ref
      .read(riderProfileProvider.notifier)
      .update((p) => p.copyWith(dob: dob));
}

Future<void> _showEmergencySheet(
  BuildContext context,
  WidgetRef ref,
  RiderProfile profile,
) {
  return _sheet(
    context,
    (_) => _EmergencySheet(
      initialName: profile.emergencyName ?? '',
      initialPhone: profile.emergencyPhone ?? '',
      onSave: (name, phone) => ref
          .read(riderProfileProvider.notifier)
          .update(
            (p) => p.copyWith(emergencyName: name, emergencyPhone: phone),
          ),
    ),
  );
}

class _EmergencySheet extends StatefulWidget {
  const _EmergencySheet({
    required this.initialName,
    required this.initialPhone,
    required this.onSave,
  });
  final String initialName;
  final String initialPhone;
  final Future<void> Function(String name, String phone) onSave;

  @override
  State<_EmergencySheet> createState() => _EmergencySheetState();
}

class _EmergencySheetState extends State<_EmergencySheet> {
  late final _name = TextEditingController(text: widget.initialName);
  late final _phone = TextEditingController(text: widget.initialPhone);
  String? _nameError;
  String? _phoneError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = RiderProfile.cleanName(_name.text);
    final phone = RiderProfile.cleanPhone(_phone.text);
    setState(() {
      _nameError = name == null ? l10n.nameInvalid : null;
      _phoneError = phone == null ? l10n.emergencyPhoneInvalid : null;
    });
    if (name == null || phone == null) return;
    await widget.onSave(name, phone);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.profileEmergency, style: text.titleLarge),
        const SizedBox(height: PrilaSpace.xs),
        Text(l10n.emergencyHint, style: text.bodySmall),
        const SizedBox(height: PrilaSpace.lg),
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          inputFormatters: [LengthLimitingTextInputFormatter(60)],
          style: text.titleSmall,
          decoration: InputDecoration(
            hintText: l10n.emergencyContactName,
            errorText: _nameError,
          ),
        ),
        const SizedBox(height: PrilaSpace.md),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onSubmitted: (_) => _save(),
          style: text.titleSmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            hintText: l10n.emergencyContactPhone,
            prefixText: '+91  ',
            errorText: _phoneError,
          ),
        ),
        const SizedBox(height: PrilaSpace.lg),
        PrilaButton(label: l10n.save, onPressed: _save),
      ],
    );
  }
}
