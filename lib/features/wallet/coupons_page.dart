import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/ui/app_transitions.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/motion/prila_tactile.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/empty_error_states.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/service_icon.dart';
import 'package:customer/features/coupons/application/coupon_providers.dart';
import 'package:customer/features/coupons/application/seen_coupons.dart';
import 'package:customer/features/coupons/data/coupon_repository.dart';
import 'package:customer/features/coupons/domain/coupon_display.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/features/wallet/application/wallet_prefs.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Queues [code] as the rider's chosen coupon for the next ride and opens destination search.
/// Confirm Ride validates it against the real trip first; only if it does not qualify does the
/// best automatic coupon take over.
void bookWithCoupon(BuildContext context, WidgetRef ref, String code) {
  ref.read(pendingCouponProvider.notifier).state = code;
  context.push('/book');
}

/// Set (then consumed by [CouponsPage]) when the rider tapped **Add coupon code**: the page opens with
/// the code field focused and the keyboard up, unlike **Coupons** which opens the browse list.
final couponCodeEntryRequestProvider = StateProvider<bool>((ref) => false);

/// "Add coupon code": opens Coupons straight into code entry (field focused, keyboard up).
void openCouponCodeEntry(BuildContext context, WidgetRef ref) {
  ref.read(couponCodeEntryRequestProvider.notifier).state = true;
  context.push('/coupons');
}

/// Full-screen "Coupons": an `Add coupon code` bar, then one flat row per offer the server lists for this
/// rider (`GET /coupons/available`) with `Book now` and `Details`. Everything shown is a server field.
class CouponsPage extends ConsumerStatefulWidget {
  const CouponsPage({super.key, this.autofocusCode = false});

  /// Focus the code field on open (also requested via [couponCodeEntryRequestProvider]).
  final bool autofocusCode;

  @override
  ConsumerState<CouponsPage> createState() => _CouponsPageState();
}

class _CouponsPageState extends ConsumerState<CouponsPage> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  String? _savedCode;
  late final bool _autofocus;

  @override
  void initState() {
    super.initState();
    final requested = ref.read(couponCodeEntryRequestProvider);
    _autofocus = widget.autofocusCode || requested;
    if (requested) {
      // One-shot: a later plain "Coupons" open must not focus the field.
      Future.microtask(() {
        if (mounted) ref.read(couponCodeEntryRequestProvider.notifier).state = false;
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final l10n = AppLocalizations.of(context);
    final code = CouponOffer.normalizeCode(_ctrl.text);
    if (code == null) {
      setState(() => _error = l10n.codeInvalid);
      return;
    }
    FocusScope.of(context).unfocus();
    // No trip yet, so the server check (`POST /coupons/validate`, COUPON_* messages) runs on Confirm Ride.
    ref.read(pendingCouponProvider.notifier).state = code;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _savedCode = code;
      _ctrl.clear();
    });
  }

  Future<void> _refresh() async {
    ref.invalidate(availableCouponsProvider);
    try {
      await ref.read(availableCouponsProvider.future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final on = ref.watch(couponsEnabledProvider);
    final async = ref.watch(availableCouponsProvider);
    final offers = async.valueOrNull ?? const <CouponOffer>[];
    // Showing the list counts as seeing it: the Home ticket stops nudging about these (they stay listed here).
    if (on && offers.isNotEmpty) {
      Future.microtask(() => ref.read(seenCouponsProvider.notifier).markSeen(offers, current: offers));
    }
    final loading = async.isLoading && !async.hasValue;

    return Scaffold(
      backgroundColor: c.bgScreen,
      appBar: AppBar(
        backgroundColor: c.bgScreen,
        leading: IconButton(
          key: const ValueKey('coupons-close'),
          tooltip: l10n.close,
          icon: const Icon(LucideIcons.x),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: Text(l10n.coupons),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: !on
            ? EmptyState(message: l10n.promoNotAvailable, icon: LucideIcons.tag)
            : RefreshIndicator(
                onRefresh: _refresh,
                child: PrilaMaxWidth(
                  child: ListView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, PrilaSpace.sm, PrilaSpace.lg, PrilaSpace.xxl),
                    children: [
                      _CodeInputCard(
                        controller: _ctrl,
                        focusNode: _focus,
                        autofocus: _autofocus,
                        error: _error,
                        savedCode: _savedCode,
                        onChanged: () => setState(() => _error = null),
                        onApply: _save,
                      ),
                      const SizedBox(height: PrilaSpace.lg),
                      if (offers.isNotEmpty && !loading) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: PrilaSpace.sm, left: 2),
                          child: Text(
                            l10n.couponsAvailable(offers.length),
                            style: text.labelLarge?.copyWith(color: c.textMuted, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      if (loading)
                        for (var i = 0; i < 3; i++)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: PrilaSpace.sm),
                            child: SkeletonBox(height: 120, radius: 16),
                          )
                      else if (offers.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: PrilaSpace.xxxl),
                          child: Column(
                            key: const ValueKey('coupons-empty'),
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(color: c.bgSecondary, shape: BoxShape.circle),
                                child: Icon(LucideIcons.tag, size: 30, color: c.textSecondary),
                              ),
                              const SizedBox(height: PrilaSpace.lg),
                              Text(l10n.noCouponsNow, textAlign: TextAlign.center, style: text.bodyLarge),
                            ],
                          ),
                        )
                      else
                        ...[
                          for (final o in offers)
                            Padding(
                              padding: const EdgeInsets.only(bottom: PrilaSpace.md),
                              child: _OfferRow(
                                key: ValueKey('coupon-${o.code}'),
                                offer: o,
                                onBook: () => bookWithCoupon(context, ref, o.code),
                                onDetails: () => _showDetails(context, o),
                              ),
                            ),
                          Container(
                            key: const ValueKey('coupons-auto-note'),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: c.bgSecondary,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: c.borderNav),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Icon(LucideIcons.sparkles, size: 16, color: c.textSecondary),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    l10n.couponsAutoNote,
                                    style: text.bodySmall?.copyWith(color: c.textSecondary, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: PrilaSpace.md),
                          Text(
                            l10n.couponsTermsNote,
                            key: const ValueKey('coupons-terms-note'),
                            textAlign: TextAlign.center,
                            style: text.bodySmall?.copyWith(color: c.textMuted, fontSize: 12),
                          ),
                        ],
                    ],
                  ),
                ),
              ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, CouponOffer offer) {
    showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: AppTransitions.sheetStyle(context),
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => _DetailsSheet(
        offer: offer,
        onBook: () {
          Navigator.of(ctx).pop();
          bookWithCoupon(context, ref, offer.code);
        },
      ),
    );
  }
}

/// Always-ready code field: ticket icon, inline uppercase input, trailing `Apply` (muted until there is text).
class _CodeInputCard extends StatelessWidget {
  const _CodeInputCard({
    required this.controller,
    this.focusNode,
    this.autofocus = false,
    required this.error,
    required this.savedCode,
    required this.onChanged,
    required this.onApply,
  });
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? error;
  final String? savedCode;
  final VoidCallback onChanged;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final hasText = controller.text.trim().isNotEmpty;
    const none = InputBorder.none;
    return Container(
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: error != null ? c.dropRed : c.borderNav),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: PrilaSpace.lg),
            child: Row(
              children: [
                Icon(LucideIcons.ticket, size: 18, color: c.textMuted),
                const SizedBox(width: PrilaSpace.md),
                Expanded(
                  child: TextField(
                    key: const ValueKey('coupon-code-input'),
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
                      LengthLimitingTextInputFormatter(24),
                      TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase())),
                    ],
                    onChanged: (_) => onChanged(),
                    onSubmitted: (_) => hasText ? onApply() : null,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.5),
                    decoration: InputDecoration(
                      hintText: l10n.couponEnterCode,
                      hintStyle: text.bodyMedium?.copyWith(color: c.textMuted),
                      filled: false,
                      isDense: true,
                      border: none,
                      enabledBorder: none,
                      focusedBorder: none,
                      errorBorder: none,
                      focusedErrorBorder: none,
                      disabledBorder: none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                PrilaPressable(
                  key: const ValueKey('coupon-code-apply'),
                  onTap: hasText ? onApply : null,
                  borderRadius: BorderRadius.circular(PrilaRadius.card),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48, minWidth: 48, maxWidth: 148),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg),
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          l10n.apply,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelLarge?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: hasText ? c.textPrimary : c.textDisabled,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.md),
              child: Text(error!, style: text.bodySmall?.copyWith(color: c.dropRed)),
            )
          else if (savedCode != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.md),
              child: Row(
                key: const ValueKey('coupon-saved'),
                children: [
                  Icon(LucideIcons.circleCheck, size: 16, color: c.pickupGreen),
                  const SizedBox(width: PrilaSpace.sm),
                  Expanded(
                    child: Text('$savedCode · ${l10n.promoSaved}', style: text.bodySmall?.copyWith(color: c.textSecondary)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

IconData _offerIcon(CouponOffer o) {
  if (o.requiresShakthi) return LucideIcons.shieldCheck;
  if (o.serviceTypes.length == 1) return serviceIcon(o.serviceTypes.first);
  return LucideIcons.tag;
}

/// One offer card: 40px soft badge, headline, dashed code pill (tap to copy), two muted lines, then a compact
/// `Book now` pill and `Details ›` side by side.
class _OfferRow extends StatelessWidget {
  const _OfferRow({super.key, required this.offer, required this.onBook, required this.onDetails});
  final CouponOffer offer;
  final VoidCallback onBook;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final lang = Localizations.localeOf(context).languageCode;
    final meta = couponMetaLine(l10n, offer);
    final dateLine = couponCardDateLine(l10n, offer, lang);
    return Container(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: c.borderNav),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: c.brandAccentSoft, shape: BoxShape.circle),
            child: Icon(_offerIcon(offer), size: 19, color: c.brandAccent),
          ),
          const SizedBox(width: PrilaSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  couponHeadline(l10n, offer),
                  style: text.titleSmall?.copyWith(fontSize: 16, fontWeight: FontWeight.w700, height: 1.25),
                ),
                const SizedBox(height: 6),
                _CodePill(code: offer.code),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(meta, style: text.bodySmall?.copyWith(color: c.textSecondary, fontSize: 13)),
                ],
                if (dateLine != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(LucideIcons.calendar, size: 14, color: c.textMuted),
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(dateLine, style: text.bodySmall?.copyWith(color: c.textMuted, fontSize: 13))),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PrilaPressable(
                      key: ValueKey('book-now-${offer.code}'),
                      onTap: onBook,
                      borderRadius: BorderRadius.circular(PrilaRadius.pill),
                      // Hugs its label (Center widthFactor 1); a full-width global button style never applies here.
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: c.brandDark, borderRadius: BorderRadius.circular(PrilaRadius.pill)),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 36),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            child: Center(
                              widthFactor: 1,
                              child: Text(
                                l10n.bookNow,
                                style: text.labelLarge?.copyWith(color: c.textOnDark, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    PrilaPressable(
                      key: ValueKey('details-${offer.code}'),
                      onTap: onDetails,
                      borderRadius: BorderRadius.circular(PrilaRadius.pill),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.couponDetails,
                                style: text.labelLarge?.copyWith(color: c.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 2),
                              Icon(LucideIcons.chevronRight, size: 14, color: c.textPrimary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral monospace code pill with a dashed hairline; tap copies the code.
class _CodePill extends StatelessWidget {
  const _CodePill({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$code. ${l10n.couponTapToCopy}',
      excludeSemantics: true,
      child: PrilaPressable(
        key: ValueKey('code-pill-$code'),
        haptic: true,
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: code));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
        },
        borderRadius: BorderRadius.circular(PrilaRadius.chip),
        child: CustomPaint(
          painter: _DashedBorderPainter(color: c.borderStrong, fill: c.bgSecondary, radius: PrilaRadius.chip),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              code,
              style: text.labelSmall?.copyWith(
                color: c.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.fill, required this.radius});
  final Color color;
  final Color fill;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.5);
    canvas.drawRRect(rrect, Paint()..color = fill);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    final path = Path()..addRRect(rrect);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, (d + 3).clamp(0, m.length)), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color || old.fill != fill || old.radius != radius;
}

/// Flat bottom sheet: the code (tap to copy), every term the server sent, and `Book with this coupon`.
class _DetailsSheet extends StatelessWidget {
  const _DetailsSheet({required this.offer, required this.onBook});
  final CouponOffer offer;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final lang = Localizations.localeOf(context).languageCode;
    final o = offer;
    final uses = [
      if (o.remainingUserUses != null) l10n.couponMetaLeft('${o.remainingUserUses}'),
      if (o.remainingTodayUses != null) l10n.couponMetaLeftToday('${o.remainingTodayUses}'),
    ].join(' · ');
    final validity = couponScheduleLine(l10n, o, lang) ?? l10n.couponNoEnd;
    final who = o.audience == 'students'
        ? l10n.couponStudentsOnly
        : o.audience == 'new_users'
            ? l10n.couponNewUsersOnly
            : l10n.couponAllRiders;
    final rows = <(String, String)>[
      (l10n.couponTermMinFare, o.minFarePaise > 0 ? inrExact(o.minFarePaise) : l10n.couponNoMinFare),
      if (o.discountType == 'percentage')
        (l10n.couponTermMaxDiscount, (o.maxDiscountPaise ?? 0) > 0 ? inrExact(o.maxDiscountPaise) : l10n.couponNoLimit),
      (
        l10n.couponTermServices,
        o.requiresShakthi
            ? l10n.couponScopeShakthi
            : o.serviceTypes.isEmpty
                ? l10n.couponAllServices
                : couponServiceNames(l10n, o),
      ),
      (l10n.couponTermCities, o.citySlugs.isEmpty ? l10n.couponAllCities : o.citySlugs.map(_title).join(', ')),
      (
        l10n.couponTermPayment,
        o.paymentMethods.isEmpty ? l10n.couponAnyPayment : couponPaymentNames(l10n, o.paymentMethods),
      ),
      (l10n.couponTermFor, who),
      if (uses.isNotEmpty) (l10n.couponTermUses, uses),
      (l10n.couponTermValidity, validity),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(PrilaSpace.lg, 0, PrilaSpace.lg, PrilaSpace.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(couponHeadline(l10n, o), style: text.titleLarge),
          if (o.title.isNotEmpty && o.title != couponHeadline(l10n, o)) ...[
            const SizedBox(height: PrilaSpace.xs),
            Text(o.title, style: text.bodyMedium?.copyWith(color: c.textSecondary)),
          ],
          if (o.description.isNotEmpty) ...[
            const SizedBox(height: PrilaSpace.xs),
            Text(o.description, style: text.bodyMedium?.copyWith(color: c.textSecondary)),
          ],
          const SizedBox(height: PrilaSpace.lg),
          Semantics(
            button: true,
            label: '${o.code}. ${l10n.couponTapToCopy}',
            child: PrilaPressable(
              key: const ValueKey('coupon-copy'),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: o.code));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
              },
              borderRadius: BorderRadius.circular(PrilaRadius.input),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.md),
                decoration: BoxDecoration(
                  color: c.brandAccentSoft,
                  borderRadius: BorderRadius.circular(PrilaRadius.input),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(color: c.brandAccent, letterSpacing: 1.5),
                          ),
                          Text(l10n.couponTapToCopy, style: text.labelMedium?.copyWith(color: c.brandAccent)),
                        ],
                      ),
                    ),
                    const SizedBox(width: PrilaSpace.sm),
                    Icon(LucideIcons.copy, size: 18, color: c.brandAccent),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: PrilaSpace.lg),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.dividerSoft),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: PrilaSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: Text(rows[i].$1, style: text.bodySmall?.copyWith(color: c.textSecondary))),
                  const SizedBox(width: PrilaSpace.md),
                  Expanded(
                    flex: 6,
                    child: Text(
                      rows[i].$2,
                      textAlign: TextAlign.end,
                      style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: PrilaSpace.lg),
          PrilaButton(key: const ValueKey('book-with-coupon'), label: l10n.bookWithCoupon, onPressed: onBook),
        ],
      ),
    );
  }

  /// "warangal" → "Warangal" (city slugs are the only place name the server sends here).
  static String _title(String slug) =>
      slug.isEmpty ? slug : slug.split('-').map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
}
