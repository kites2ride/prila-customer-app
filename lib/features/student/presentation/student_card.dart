import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Account tab entry for Student ID verification. Flat card; status comes only from the server.
class StudentCard extends ConsumerWidget {
  const StudentCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final p = ref.watch(accountProfileProvider).valueOrNull;
    if (p == null) return const SizedBox.shrink(); // offline / loading: never guess a status

    final (String pill, Color pillBg, Color pillFg, String sub) = switch (p.studentStatus) {
      'pending' => (l10n.studentPendingPill, c.warnSoft, c.warnAccent, l10n.studentPendingSub),
      'approved' => (
        l10n.studentVerifiedBadge,
        c.pickupGreenSoft,
        c.pickupGreen,
        p.studentVerifiedUntil == null
            ? ''
            : l10n.studentValidUntil(DateFormat('dd MMM yyyy').format(p.studentVerifiedUntil!)),
      ),
      'rejected' => (
        l10n.studentFailedPill,
        c.dropRedSoft,
        c.dropRed,
        p.studentRejectionReason ?? '',
      ),
      'expired' => (l10n.studentExpiredPill, c.warnSoft, c.warnAccent, l10n.studentExpiredSub),
      _ => ('', c.bgSecondary, c.textSecondary, l10n.studentNoneSub),
    };
    final canUpload = p.studentStatus == 'none' || p.studentStatus == 'rejected' || p.studentStatus == 'expired';
    final reupload = p.studentStatus == 'rejected' || p.studentStatus == 'expired';

    return Container(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.borderDefault),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: canUpload && !reupload ? () => context.push('/student-verification') : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.graduationCap, color: c.textPrimary),
                const SizedBox(width: PrilaSpace.md),
                Expanded(child: Text(l10n.studentPerksTitle, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
                if (pill.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(999)),
                    child: Text(pill, style: text.labelMedium?.copyWith(color: pillFg, fontWeight: FontWeight.w700)),
                  )
                else
                  Icon(LucideIcons.chevronRight, color: c.textMuted),
              ],
            ),
            if (sub.isNotEmpty) ...[
              const SizedBox(height: PrilaSpace.sm),
              Text(sub, style: text.bodyMedium?.copyWith(color: c.textSecondary)),
            ],
            if (reupload) ...[
              const SizedBox(height: PrilaSpace.md),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: () => context.push('/student-verification'),
                  child: Text(l10n.studentReupload),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
