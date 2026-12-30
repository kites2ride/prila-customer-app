import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/ads/application/ad_providers.dart';
import 'package:customer/l10n/app_localizations.dart';

/// Home promo card (server `home_promo`). Flat dark surface with a 1dp border:
/// - optional 16:9 image on top (Admin uploads any ratio; it is cropped to fill, never stretched);
/// - optional title / message row with the CTA button (only when the promo has a valid link);
/// - ✕ to dismiss (frequency capping is handled by the caller).
/// Image-only promos show just the image (tapping it runs the link). If the image cannot load it is dropped
/// silently; an image-only promo whose image fails hides itself.
class HomePromoBanner extends ConsumerStatefulWidget {
  const HomePromoBanner({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.cta,
    required this.onTap,
    required this.onDismiss,
    super.key,
  });

  final String title;
  final String subtitle;
  final String? imageUrl;
  final String cta;
  final VoidCallback? onTap;
  final VoidCallback onDismiss;

  /// Same ratio the Admin preview uses for the Home promo image.
  static const imageAspectRatio = 16 / 9;

  @override
  ConsumerState<HomePromoBanner> createState() => _HomePromoBannerState();
}

class _HomePromoBannerState extends ConsumerState<HomePromoBanner> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(HomePromoBanner old) {
    super.didUpdateWidget(old);
    if (old.imageUrl != widget.imageUrl) _imageFailed = false;
  }

  void _onImageError() {
    if (mounted && !_imageFailed) setState(() => _imageFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final l10n = AppLocalizations.of(context);
    final url = widget.imageUrl;
    final showImage = url != null && url.isNotEmpty && !_imageFailed;
    final hasText = widget.title.isNotEmpty;
    if (!showImage && !hasText) return const SizedBox.shrink();

    final image = showImage
        ? Semantics(
            image: true,
            button: widget.onTap != null,
            label: hasText ? widget.title : l10n.promoImageLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: AspectRatio(
                aspectRatio: HomePromoBanner.imageAspectRatio,
                child: ColoredBox(
                  color: c.bgSecondary, // flat placeholder while loading
                  child: ref.watch(adImageBuilderProvider)(
                    url,
                    onLoaded: () {},
                    onError: _onImageError,
                  ),
                ),
              ),
            ),
          )
        : null;

    final textRow = hasText
        ? Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              PrilaSpace.lg,
              PrilaSpace.md,
              // Leave room for the ✕ when there is no image above to carry it.
              showImage ? PrilaSpace.lg : 44,
              PrilaSpace.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.textOnDark,
                        ),
                      ),
                      if (widget.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: c.textOnDarkMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.onTap != null) ...[
                  const SizedBox(width: PrilaSpace.md),
                  Material(
                    color: c.brandAccent,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: widget.onTap,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36, minWidth: 64),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              widget.cta,
                              style: text.labelMedium?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.textOnAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          )
        : null;

    return Container(
      key: const ValueKey('home-promo-card'),
      constraints: BoxConstraints(minHeight: hasText && !showImage ? 72 : 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.brandDark,
        borderRadius: BorderRadius.circular(PrilaRadius.card),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [?image, ?textRow],
          ),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: Semantics(
              button: true,
              label: l10n.promoDismiss,
              child: InkWell(
                key: const ValueKey('home-promo-dismiss'),
                onTap: widget.onDismiss,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 48,
                  height: 48,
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
    );
  }
}
