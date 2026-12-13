import 'package:flutter/material.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/profile/data/account_profile.dart';
import 'package:customer/core/widgets/slide_to_confirm.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:customer/core/config/bootstrap_provider.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/locale/locale_controller.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/theme/theme_mode_controller.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/account/domain/account_menu.dart';
import 'package:customer/features/account/presentation/account_actions.dart';
import 'package:customer/features/account/presentation/account_icons.dart';
import 'package:customer/features/auth/data/auth_repository.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/profile/application/profile_controller.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/features/student/presentation/student_card.dart';
import 'package:customer/features/wallet/data/wallet_repository.dart';
import 'package:customer/features/wallet/domain/wallet_summary.dart';
import 'package:customer/features/wallet/presentation/wallet_sheets.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Account tab. Fixed, polished structure: profile → quick actions → growth cards → app & more → log out.
/// Extra sections the server sends (bootstrap `account` menu) are rendered between the growth cards and
/// "App & More". Device-level rows (SOS, dark mode, language, log out) never depend on the server.
class AccountTab extends ConsumerWidget {
  const AccountTab({super.key, required this.onSelectTab});

  /// Switches the home shell tab (0 home · 1 rides · 2 wallet · 3 account).
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final cfg = ref.watch(bootstrapProvider).valueOrNull;
    final flags = cfg?.flags ?? const <String, bool>{};
    final studentOn = cfg?.studentOffersEnabled ?? true;
    final lang = Localizations.localeOf(context).languageCode;
    final sections = (cfg?.account ?? AccountMenu.empty).sections;
    final summary = ref.watch(walletSummaryProvider).valueOrNull ?? WalletSummary.empty;
    // Coupons master switch: off = no coupon card. The count is the server's list for this rider.
    final couponsOn = ref.watch(couponsEnabledProvider);
    final offerCount = couponsOn ? (ref.watch(availableCouponsProvider).valueOrNull?.length ?? 0) : 0;
    final couponCount = couponsOn ? (offerCount > 0 ? offerCount : summary.promos.length) : 0;
    final phone = ref.watch(riderPhoneProvider).valueOrNull;
    final profile = ref.watch(riderProfileProvider);

    void snack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

    Future<void> sos() async {
      HapticFeedback.heavyImpact();
      try {
        await ref.read(devicesRepositoryProvider).triggerSos(
          emergencyContactName: profile.emergencyName,
          emergencyContactPhone: profile.emergencyPhone,
        );
        if (context.mounted) snack(l10n.sosSent);
      } catch (e) {
        if (context.mounted) snack(e.toString());
      }
    }

    // SOS needs a deliberate slide: a pocket tap must never alert support and contacts.
    Future<void> confirmSos() async {
      final go = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.sosSheetTitle, style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(l10n.sosSheetBody, style: Theme.of(ctx).textTheme.bodyMedium),
                const SizedBox(height: 20),
                SlideToConfirm(
                  danger: true,
                  label: l10n.slideToSendSos,
                  onConfirmed: () => Navigator.of(ctx).pop(true),
                ),
              ],
            ),
          ),
        ),
      );
      if (go == true && context.mounted) await sos();
    }

    final tileSections = sections.where((s) => s.layout == AccountLayout.tiles).toList();
    final otherSections = sections.where((s) => s.layout != AccountLayout.tiles).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.lg, PrilaSpace.lg, PrilaSpace.lg + context.navBottomSpace + MediaQuery.paddingOf(context).bottom),
        children: [
          PrilaMaxWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Profile ────────────────────────────────────────────────
                _ProfileHeader(
                  name: profile.name ?? summary.riderName ?? l10n.riderDefaultName,
                  phone: phone,
                  rating: summary.riderRating,
                  onTapAvatar: () => context.push('/profile'),
                ).prilaEnter(context),
                if (studentOn && ref.watch(accountProfileProvider).valueOrNull?.isStudentEligible == true) ...[
                  const SizedBox(height: PrilaSpace.sm),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: c.pickupGreenSoft, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        l10n.studentBadge,
                        style: text.labelMedium?.copyWith(color: c.pickupGreen, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: PrilaSpace.lg),
                if (studentOn) ...[
                  const StudentCard().prilaEnter(context, index: 1),
                  const SizedBox(height: PrilaSpace.lg),
                ],

                // ── Quick actions 2×2 (Wallet / Rides live in the bottom bar) ─
                Row(
                  children: [
                    Expanded(
                      child: _QuickCard(
                        tint: 'sky',
                        icon: LucideIcons.lifeBuoy,
                        label: l10n.helpTitle,
                        onTap: () => snack(cfg?.supportPhone ?? l10n.support),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickCard(
                        tint: 'rose',
                        icon: LucideIcons.shieldAlert,
                        label: l10n.safetySos,
                        emphasize: true,
                        onTap: confirmSos,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _QuickCard(
                        tint: 'slate',
                        icon: LucideIcons.bookmark,
                        label: l10n.savedPlaces,
                        onTap: () => context.push('/saved-places'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _QuickCard(
                        tint: 'amber',
                        icon: LucideIcons.bell,
                        label: l10n.notifications,
                        onTap: () => context.push('/notifications'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: PrilaSpace.lg),

                // ── Growth cards ───────────────────────────────────────────
                _GrowthCard(
                  tint: 'slate',
                  icon: LucideIcons.gift,
                  title: l10n.inviteFriendsTitle,
                  subtitle: summary.referralRewardPaise != null
                      ? l10n.inviteFriendsSub(rupeesExact(summary.referralRewardPaise))
                      : l10n.inviteFriendsSubGeneric,
                  link: l10n.shareCode,
                  onTap: () => showInviteSheet(context, ref),
                ),
                // Only when the server really has coupons for this rider (never a made-up claim).
                if (couponsOn && couponCount > 0) ...[
                  const SizedBox(height: PrilaSpace.md),
                  _GrowthCard(
                    tint: 'pink',
                    icon: LucideIcons.percent,
                    title: couponCount > 1 ? l10n.couponsMultipleTitle : l10n.couponWaitingTitle,
                    subtitle: l10n.couponsAutoSub,
                    onTap: () => context.push('/coupons'),
                  ),
                ],

                // ── Server-driven extras ───────────────────────────────────
                for (final s in tileSections) _TileGrid(items: AccountMenu.visible(s, flags), lang: lang, onTap: (i) => _run(context, i)),
                for (final s in otherSections)
                  _SectionView(section: s, flags: flags, lang: lang, soonLabel: l10n.acctSoon, onTap: (i) => _run(context, i)),

                // ── App & More ─────────────────────────────────────────────
                const SizedBox(height: PrilaSpace.xl),
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(l10n.appAndMore, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: c.textMuted)),
                ),
                _Group(
                  children: [
                    _IconRow(
                      tint: 'green',
                      icon: serviceIcon('bike'),
                      title: l10n.earnTitle,
                      subtitle: l10n.earnSub,
                      trailing: const _Chevron(),
                      onTap: () => context.push('/coming-soon/earn'),
                    ),
                    _IconRow(
                      tint: 'slate',
                      icon: dark ? LucideIcons.moon : LucideIcons.sun,
                      title: l10n.darkMode,
                      trailing: Switch(
                        value: mode == ThemeMode.dark,
                        activeTrackColor: c.textPrimary,
                        onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                      ),
                      onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                    ),
                    _IconRow(
                      tint: 'slate',
                      icon: LucideIcons.languages,
                      title: l10n.language,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(locale.languageCode == 'te' ? l10n.langTelugu : l10n.langEnglish, style: text.bodySmall),
                          const SizedBox(width: 4),
                          const _Chevron(),
                        ],
                      ),
                      onTap: () => pickLanguage(context, ref),
                    ),
                  ],
                ),

                // ── Settings ───────────────────────────────────────────────
                const SizedBox(height: PrilaSpace.lg),
                _Group(
                  children: [
                    _IconRow(
                      tint: 'slate',
                      icon: LucideIcons.settings,
                      title: l10n.settingsTitle,
                      subtitle: l10n.settingsSubtitle,
                      trailing: const _Chevron(),
                      onTap: () => context.push('/settings'),
                    ),
                  ],
                ),
                const SizedBox(height: PrilaSpace.md),
                const _VersionFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, AccountItem item) => runAccountAction(context, item.action, pageId: item.id, onSelectTab: onSelectTab);
}

/// Language picker sheet (English / తెలుగు), persisted by [localeProvider].
Future<void> pickLanguage(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final current = ref.read(localeProvider).languageCode;
  return showModalBottomSheet<void>(
    context: context,
    builder: (ctx) {
      final c = ctx.prilaColors;
      Widget option(String code, String label) => ListTile(
            minTileHeight: 56,
            title: Text(label, style: Theme.of(ctx).textTheme.titleSmall),
            trailing: current == code ? Icon(LucideIcons.circleCheck, color: c.textPrimary) : Icon(LucideIcons.circle, color: c.borderStrong),
            onTap: () {
              ref.read(localeProvider.notifier).set(code);
              Navigator.of(ctx).pop();
            },
          );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: PrilaSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.sm),
                child: Text(l10n.languageTitle, style: Theme.of(ctx).textTheme.titleLarge),
              ),
              option('en', l10n.langEnglish),
              option('te', l10n.langTelugu),
            ],
          ),
        ),
      );
    },
  );
}

/// Name, phone and (only when the server has one) a rating badge on the left; avatar on the right.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.phone, required this.rating, required this.onTapAvatar});
  final String name;
  final String? phone;
  final double? rating;
  final VoidCallback onTapAvatar;

  String? get _phone {
    final p = phone?.trim();
    if (p == null || p.isEmpty) return null;
    return RegExp(r'^\d{10}$').hasMatch(p) ? '+91 $p' : p;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final neutral = c.serviceTint('slate');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.headlineSmall),
              if (_phone != null) ...[
                const SizedBox(height: 2),
                Text(_phone!, style: text.bodySmall?.copyWith(fontSize: 13)),
              ],
              if (rating != null) ...[
                const SizedBox(height: PrilaSpace.sm),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.bgPrimary,
                    borderRadius: BorderRadius.circular(PrilaRadius.pill),
                    border: Border.all(color: c.borderNav),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.star, size: 13, color: c.ratingAmber),
                      const SizedBox(width: 4),
                      Text(rating!.toStringAsFixed(1), style: text.labelMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: c.textPrimary)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: PrilaSpace.lg),
        Semantics(
          button: true,
          label: name,
          child: GestureDetector(
            onTap: onTapAvatar,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: neutral.fill,
                border: Border.all(color: neutral.border, width: 1.5),
              ),
              child: Icon(LucideIcons.user, size: 26, color: neutral.icon),
            ),
          ),
        ),
      ],
    );
  }
}

/// White 16px card with a 1px border used for every grouped block.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderNav),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 66, endIndent: 16, color: c.dividerSoft),
            children[i],
          ],
        ],
      ),
    ).prilaEnter(context, index: 2);
  }
}

/// Compact 2×2 card: fixed 54px height, 32px tinted badge + single-line label (scaled down, never
/// wrapped). [emphasize] adds the rose border for emergencies.
class _QuickCard extends StatelessWidget {
  const _QuickCard({required this.tint, required this.icon, required this.label, required this.onTap, this.emphasize = false});
  final String tint;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final t = c.serviceTint(tint);
    final radius = BorderRadius.circular(14);
    return SizedBox(
      height: 54,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: c.bgPrimary,
          shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: emphasize ? t.border : c.borderNav)),
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: t.fill, borderRadius: BorderRadius.circular(9)),
                    child: Icon(icon, size: 18, color: t.icon),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w600, letterSpacing: -0.2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Highlight card: title + subtitle (+ optional accent link) on the left, 48px tinted tile on the right.
class _GrowthCard extends StatelessWidget {
  const _GrowthCard({required this.tint, required this.icon, required this.title, required this.subtitle, this.link, required this.onTap});
  final String tint;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? link;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final t = c.serviceTint(tint);
    final radius = BorderRadius.circular(PrilaRadius.card);
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: c.bgPrimary,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: c.borderNav)),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(PrilaSpace.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(subtitle, style: text.bodySmall?.copyWith(fontSize: 12.5, fontWeight: FontWeight.w400)),
                      if (link != null) ...[
                        const SizedBox(height: PrilaSpace.sm),
                        Text(link!, style: text.labelMedium?.copyWith(fontWeight: FontWeight.w600, color: c.textPrimary)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: PrilaSpace.md),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: t.fill, borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, size: 24, color: t.icon),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// List row: 38px tinted icon box, title (+ subtitle), trailing widget.
class _IconRow extends StatelessWidget {
  const _IconRow({required this.tint, required this.icon, required this.title, this.subtitle, this.trailing, required this.onTap});
  final String tint;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final t = c.serviceTint(tint);
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: t.fill, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, size: 20, color: t.icon),
                ),
                const SizedBox(width: PrilaSpace.md + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      if (subtitle != null) Text(subtitle!, style: text.bodySmall),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: PrilaSpace.sm), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) => Icon(LucideIcons.chevronRight, size: 18, color: context.prilaColors.textMuted);
}

// ── Server-driven extras (bootstrap `account` menu) ───────────────────────────

class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.items, required this.lang, required this.onTap});
  final List<AccountItem> items;
  final String lang;
  final ValueChanged<AccountItem> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: PrilaSpace.md),
      child: LayoutBuilder(
        builder: (context, c) {
          const gap = PrilaSpace.md;
          final w = (c.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final i in items)
                SizedBox(
                  width: w,
                  child: _QuickCard(tint: 'slate', icon: accountIcon(i.icon), label: i.title.resolve(lang), onTap: () => onTap(i)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({required this.section, required this.flags, required this.lang, required this.soonLabel, required this.onTap});
  final AccountSection section;
  final Map<String, bool> flags;
  final String lang;
  final String soonLabel;
  final ValueChanged<AccountItem> onTap;

  @override
  Widget build(BuildContext context) {
    final items = AccountMenu.visible(section, flags);
    if (items.isEmpty) return const SizedBox.shrink();
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final title = section.title.resolve(lang);

    if (section.layout == AccountLayout.hero) {
      return Padding(
        padding: const EdgeInsets.only(top: PrilaSpace.md),
        child: Column(
          children: [
            for (final i in items) ...[
              Material(
                color: c.brandDark,
                borderRadius: BorderRadius.circular(PrilaRadius.card),
                child: InkWell(
                  borderRadius: BorderRadius.circular(PrilaRadius.card),
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.all(PrilaSpace.xl),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(i.title.resolve(lang), style: text.titleLarge?.copyWith(color: c.textOnDark)),
                              if (i.subtitle.resolve(lang).isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(i.subtitle.resolve(lang), style: text.bodyMedium?.copyWith(color: c.textOnDarkMuted)),
                              ],
                            ],
                          ),
                        ),
                        Icon(accountIcon(i.icon), color: c.textOnDark, size: 28),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: PrilaSpace.md),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: PrilaSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: c.textMuted)),
            ),
          _Group(
            children: [
              for (final i in items)
                _IconRow(
                  tint: 'slate',
                  icon: accountIcon(i.icon),
                  title: i.title.resolve(lang),
                  subtitle: i.subtitle.resolve(lang).isEmpty ? null : i.subtitle.resolve(lang),
                  trailing: i.status == AccountItemStatus.soon
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: c.bgSecondary, borderRadius: BorderRadius.circular(PrilaRadius.pill)),
                          child: Text(soonLabel, style: text.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
                        )
                      : const _Chevron(),
                  onTap: () => onTap(i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Prila v1.0.0", muted and centred under Log Out.
class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snap) {
        final v = snap.data?.version;
        return Center(
          child: Text(
            v == null ? 'Prila' : 'Prila v$v',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 11.5, color: c.textDisabled),
          ),
        );
      },
    );
  }
}
