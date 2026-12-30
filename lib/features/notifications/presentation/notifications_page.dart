import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/errors/error_text.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/features/notifications/application/notification_inbox.dart';
import 'package:customer/features/push/data/devices_repository.dart';
import 'package:customer/features/push/push_navigation.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/home/application/home_tab_request.dart';
import 'package:customer/features/push/push_bootstrap.dart' show syncCityTopic;
import 'package:customer/l10n/app_localizations.dart';

/// Kept for callers that still read the plain list.
final notificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.watch(devicesRepositoryProvider).notifications();
});

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  /// null = All, 'ride' = Rides, 'offer' = Offers.
  String? _filter;

  void _refresh() {
    ref.invalidate(inboxProvider);
    ref.invalidate(unreadNotificationsProvider);
  }

  Future<void> _markAll() async {
    await ref.read(devicesRepositoryProvider).markAllRead();
    _refresh();
  }

  Future<void> _open(Map<String, dynamic> n) async {
    final id = n['id'] as String?;
    if (id != null && n['isRead'] != true) {
      await ref.read(devicesRepositoryProvider).markRead(id);
      _refresh();
    }
    final data = <String, dynamic>{
      if (n['data'] is Map) ...(n['data'] as Map).cast<String, dynamic>(),
      'type': n['type'],
    };
    if (!mounted) return;
    openCustomerPushTarget(
      data,
      couponsEnabled: ref.read(couponsEnabledProvider),
      go: context.go,
      push: context.push,
      selectTab: (i) => ref.read(homeTabRequestProvider.notifier).state = i,
    );
  }

  Future<void> _preferences() async {
    final l10n = AppLocalizations.of(context);
    var promo = await loadPromoOptIn();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(PrilaRadius.sheet)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(PrilaSpace.xxl, PrilaSpace.xl, PrilaSpace.xxl, PrilaSpace.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.notifPreferences,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: PrilaSpace.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.notifRideUpdates),
                  subtitle: Text(l10n.notifAlwaysOn),
                  value: true,
                  onChanged: null, // ride updates are always on
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.notifOffersPromos),
                  value: promo,
                  onChanged: (v) async {
                    setSheet(() => promo = v);
                    await savePromoOptIn(v);
                    try {
                      await ref.read(devicesRepositoryProvider).setPromoOptIn(v);
                    } catch (_) {
                      setSheet(() => promo = !v);
                      await savePromoOptIn(!v);
                      return;
                    }
                    // Offers off = leave the city topic; back on = join it again.
                    await syncCityTopic(ProviderScope.containerOf(context, listen: false));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final async = ref.watch(inboxProvider(_filter));
    final unread = async.valueOrNull?.unread ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.notificationsTitle,
          style: text.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        actions: [
          // Icon, not a text button: a long Telugu label would squeeze the title off the bar.
          IconButton(
            tooltip: l10n.markAllRead,
            onPressed: unread > 0 ? _markAll : null,
            icon: const Icon(LucideIcons.checkCheck, size: 20),
          ),
          IconButton(
            tooltip: l10n.notifPreferences,
            onPressed: _preferences,
            icon: const Icon(LucideIcons.slidersHorizontal, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.lg, PrilaSpace.sm),
            // Scrolls sideways when Telugu / large text make the three chips wider than the screen.
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in [(null, l10n.filterAll), ('ride', l10n.filterRides), ('offer', l10n.filterOffers)])
                    Padding(
                      padding: const EdgeInsets.only(right: PrilaSpace.sm),
                      child: ChoiceChip(
                        label: Text(f.$2),
                        selected: _filter == f.$1,
                        onSelected: (_) => setState(() => _filter = f.$1),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const ShimmerLoader(),
              error: (e, _) => ErrorState(message: errorText(l10n, e), onRetry: _refresh),
              data: (inbox) {
                final items = inbox.items;
                if (items.isEmpty) {
                  return EmptyState(message: l10n.noNotifications, icon: LucideIcons.bell);
                }
                final now = DateTime.now();
                bool isToday(Map<String, dynamic> n) {
                  final d = DateTime.tryParse('${n['createdAt']}')?.toLocal();
                  return d != null && d.year == now.year && d.month == now.month && d.day == now.day;
                }

                final today = items.where(isToday).toList();
                final earlier = items.where((n) => !isToday(n)).toList();
                return RefreshIndicator(
                  onRefresh: () async => _refresh(),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.xxl),
                    children: [
                      if (today.isNotEmpty) ...[
                        _SectionLabel(l10n.groupToday),
                        for (final (i, n) in today.indexed) _NotificationTile(n: n, onTap: () => _open(n)).prilaEnter(context, index: i),
                      ],
                      if (earlier.isNotEmpty) ...[
                        _SectionLabel(l10n.groupEarlier),
                        for (final (i, n) in earlier.indexed) _NotificationTile(n: n, onTap: () => _open(n)).prilaEnter(context, index: i + today.length),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      backgroundColor: c.bgScreen,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Padding(
      padding: const EdgeInsets.only(top: PrilaSpace.lg, bottom: PrilaSpace.sm),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c.textMuted, fontWeight: FontWeight.w600),
      ),
    );
  }
}

IconData _iconFor(String? category) => switch (category) {
  'ride' => LucideIcons.car,
  'chat' => LucideIcons.messageCircle,
  'offer' => LucideIcons.gift,
  'earnings' => LucideIcons.wallet,
  'safety' => LucideIcons.shieldAlert,
  _ => LucideIcons.bell,
};

String _ago(BuildContext context, DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return AppLocalizations.of(context).justNow;
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  return '${diff.inDays}d';
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.n, required this.onTap});
  final Map<String, dynamic> n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final unread = n['isRead'] != true;
    final image = n['imageUrl'] as String?;
    final when = _ago(context, DateTime.tryParse('${n['createdAt']}')?.toLocal());
    return Padding(
      padding: const EdgeInsets.only(bottom: PrilaSpace.sm),
      child: Material(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(PrilaSpace.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(PrilaRadius.card),
              border: Border.all(color: c.borderDefault),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.brandAccentSoft, borderRadius: BorderRadius.circular(12)),
                  child: Icon(_iconFor(n['category'] as String?), size: 20, color: c.brandAccent),
                ),
                const SizedBox(width: PrilaSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              n['title']?.toString() ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleSmall?.copyWith(fontWeight: unread ? FontWeight.w700 : FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: PrilaSpace.sm),
                          Text(
                            when,
                            style: text.labelSmall?.copyWith(
                              color: c.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        n['body']?.toString() ?? '',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: c.textSecondary),
                      ),
                      if (image != null && image.isNotEmpty) ...[
                        const SizedBox(height: PrilaSpace.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            image,
                            height: 96,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (unread)
                  Padding(
                    padding: const EdgeInsets.only(left: PrilaSpace.sm, top: 6),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: c.brandAccent, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
