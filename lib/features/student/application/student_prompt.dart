import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/profile/data/account_profile.dart' show ageOn;
import 'package:customer/l10n/app_localizations.dart';

/// Local record of "Not now" taps (epoch millis). Device-only: it only paces a polite nudge.
class StudentPromptStore {
  static const _key = 'student_prompt_dismissals';

  static Future<List<int>> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getStringList(_key) ?? const [];
      return raw.map(int.tryParse).whereType<int>().toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> recordDismissal(DateTime now) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = <String>[...(prefs.getStringList(_key) ?? const <String>[]), '${now.millisecondsSinceEpoch}'];
      await prefs.setStringList(_key, list);
    } catch (_) {
      // best effort
    }
  }
}

const studentPromptMaxDismissals = 3;
const studentPromptCooldown = Duration(days: 7);

/// All four rules must hold. `maxAge` comes from the admin config (bootstrap), never a constant.
bool shouldShowStudentPrompt({
  required bool enabled,
  required int maxAge,
  required DateTime? dob,
  required String studentStatus,
  required List<int> dismissals,
  required DateTime now,
}) {
  if (!enabled || dob == null) return false;
  if (ageOn(dob, now) >= maxAge) return false;
  if (studentStatus == 'pending' || studentStatus == 'approved') return false;
  if (dismissals.length >= studentPromptMaxDismissals) return false;
  if (dismissals.isNotEmpty) {
    final last = DateTime.fromMillisecondsSinceEpoch(dismissals.reduce((a, b) => a > b ? a : b));
    if (now.difference(last) < studentPromptCooldown) return false;
  }
  return true;
}

/// Student Perks showcase right after Basic Details. Shown once: enabled, young enough,
/// not already pending/approved, and never seen on this device.
bool shouldShowStudentShowcase({
  required bool enabled,
  required int maxAge,
  required DateTime? dob,
  required String studentStatus,
  required bool seen,
  required DateTime now,
}) {
  if (seen || !enabled || dob == null) return false;
  if (ageOn(dob, now) >= maxAge) return false;
  return studentStatus != 'pending' && studentStatus != 'approved';
}

Future<void> showStudentPromptSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: AppTransitions.sheetStyle(context),
    showDragHandle: true,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      final c = ctx.prilaColors;
      final text = Theme.of(ctx).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(PrilaSpace.xl, PrilaSpace.sm, PrilaSpace.xl, PrilaSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(LucideIcons.graduationCap, size: 32, color: c.textPrimary),
              const SizedBox(height: PrilaSpace.md),
              Text(l10n.studentPromptTitle, style: text.titleLarge),
              const SizedBox(height: PrilaSpace.sm),
              Text(l10n.studentPromptBody, style: text.bodyMedium?.copyWith(color: c.textSecondary)),
              const SizedBox(height: PrilaSpace.xl),
              PrilaButton(
                label: l10n.uploadCollegeId,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.push('/student-verification');
                },
              ),
              const SizedBox(height: PrilaSpace.sm),
              PrilaButton(
                label: l10n.notNow,
                kind: PrilaButtonKind.secondary,
                onPressed: () async {
                  await StudentPromptStore.recordDismissal(DateTime.now());
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
