import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/ads/application/ad_providers.dart';
import 'package:customer/features/ads/data/ads_repository.dart';
import 'package:customer/features/ads/domain/ad_banner.dart';
import 'package:customer/l10n/app_localizations.dart';

/// In-app routes an ad may open. Anything else is ignored, so a typo in the admin panel can never crash a tap.
const adInAppRoutes = {'/coupons', '/saved-places', '/student-perks', '/notifications'};

/// A flat, aspect-ratio-locked sponsored banner. Collapses to nothing (never an error) when there is no ad,
/// the request fails, or the image cannot load. The box is reserved at its slot's ratio while loading, so
/// nothing below it jumps when the image arrives.
class DynamicAdBanner extends ConsumerStatefulWidget {
  const DynamicAdBanner({required this.slot, this.district, this.dismissible = false, super.key});

  final AdSlot slot;

  /// Overrides the rider's current city (rarely needed).
  final String? district;
  final bool dismissible;

  @override
  ConsumerState<DynamicAdBanner> createState() => _DynamicAdBannerState();
}

class _DynamicAdBannerState extends ConsumerState<DynamicAdBanner> {
  final Set<String> _impressed = {};
  final Set<String> _failed = {};
  bool _dismissed = false;

  void _onLoaded(AdBanner ad) {
    if (!mounted || !_impressed.add(ad.id)) return;
    ref.read(adsRepositoryProvider).trackImpression(ad.id);
  }

  void _onError(AdBanner ad) {
    if (!mounted || !_failed.add(ad.id)) return;
    setState(() {});
  }

  Future<void> _tap(AdBanner ad) async {
    ref.read(adsRepositoryProvider).trackClick(ad.id);
    final v = ad.ctaValue?.trim() ?? '';
    if (ad.ctaType == AdCtaType.none || v.isEmpty) return;
    try {
      switch (ad.ctaType) {
        case AdCtaType.inApp:
          if (adInAppRoutes.contains(v) && mounted) await context.push(v);
        case AdCtaType.whatsapp:
          await _launch(_whatsappUri(v));
        case AdCtaType.call:
          await _launch(Uri.tryParse(v.startsWith('tel:') ? v : 'tel:$v'));
        case AdCtaType.webUrl:
          final u = Uri.tryParse(v);
          if (u != null && u.scheme == 'https') await _launch(u);
        case AdCtaType.none:
          break;
      }
    } catch (_) {
      // a tap that cannot open anything does nothing
    }
  }

  static Uri? _whatsappUri(String v) {
    if (v.startsWith('https://wa.me/') || v.startsWith('https://api.whatsapp.com/')) return Uri.tryParse(v);
    final digits = v.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 8 ? Uri.parse('https://wa.me/$digits') : null;
  }

  Future<void> _launch(Uri? u) async {
    if (u == null) return;
    await launchUrl(u, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final lang = Localizations.localeOf(context).languageCode;
    final district = widget.district ?? ref.watch(adDistrictProvider);
    final ads = ref.watch(activeAdsProvider((slot: widget.slot, district: district, lang: lang)));
    final list = ads.valueOrNull;
    if (list == null) return const SizedBox.shrink(); // loading or failed: no placeholder, no shift
    AdBanner? ad;
    for (final a in list) {
      if (!_failed.contains(a.id)) {
        ad = a;
        break;
      }
    }
    if (ad == null) return const SizedBox.shrink();
    final shown = ad;

    final theme = Theme.of(context);
    final c = context.prilaColors;
    final l10n = AppLocalizations.of(context);
    final image = ref.watch(adImageBuilderProvider)(
      shown.imageFor(lang),
      onLoaded: () => _onLoaded(shown),
      onError: () => _onError(shown),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PrilaSpace.sm),
      child: AspectRatio(
        aspectRatio: widget.slot.aspectRatio,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.bgSecondary,
            borderRadius: BorderRadius.circular(PrilaRadius.input),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                button: shown.ctaType != AdCtaType.none,
                label: shown.title.isEmpty ? l10n.adSponsored : '${l10n.adSponsored}: ${shown.title}',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _tap(shown),
                  child: image,
                ),
              ),
              PositionedDirectional(
                top: 6,
                end: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.bgPrimary,
                    borderRadius: BorderRadius.circular(PrilaRadius.chip),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Text(l10n.adSponsored, style: theme.textTheme.labelSmall?.copyWith(color: c.textSecondary)),
                ),
              ),
              if (widget.dismissible)
                PositionedDirectional(
                  top: 2,
                  start: 2,
                  child: Semantics(
                    button: true,
                    label: l10n.adDismiss,
                    child: InkWell(
                      onTap: () => setState(() => _dismissed = true),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: c.bgPrimary,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Icon(LucideIcons.x, size: 14, color: c.textSecondary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
