import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/features/student/domain/perk_slide.dart';
import 'package:customer/l10n/app_localizations.dart';

const _autoAdvance = Duration(seconds: 4);

/// Swipeable Student Perks slides: a 4:3 visual, bold title and short subtitle per page.
/// Auto-advances every 4 s until the rider swipes, and never loops. Dots are drawn by the caller
/// (pinned footer) or by [showDots] (compact header).
class StudentPerksCarousel extends StatefulWidget {
  const StudentPerksCarousel({super.key, required this.slides, this.onPageChanged, this.showDots = false});

  final List<StudentPerkSlide> slides;
  final ValueChanged<int>? onPageChanged;
  final bool showDots;

  @override
  State<StudentPerksCarousel> createState() => _StudentPerksCarouselState();
}

class _StudentPerksCarouselState extends State<StudentPerksCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.slides.length > 1) {
      _timer = Timer.periodic(_autoAdvance, (_) => _tick());
    }
  }

  void _tick() {
    if (!mounted || !_controller.hasClients) return;
    if (_index >= widget.slides.length - 1) {
      _stopAuto();
      return;
    }
    if (MediaQuery.of(context).disableAnimations) {
      _controller.jumpToPage(_index + 1);
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  void _stopAuto() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopAuto();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = NotificationListener<ScrollStartNotification>(
      // A finger on the pager (not our own animateTo) ends the auto-advance for good.
      onNotification: (n) {
        if (n.dragDetails != null) _stopAuto();
        return false;
      },
      child: PageView.builder(
        controller: _controller,
        itemCount: widget.slides.length,
        onPageChanged: (i) {
          setState(() => _index = i);
          widget.onPageChanged?.call(i);
        },
        itemBuilder: (_, i) => _PerkPage(slide: widget.slides[i]),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        // Full-screen use gives us a bounded height; the compact header (inside a list) computes one.
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final height = box.hasBoundedHeight ? box.maxHeight : box.maxWidth * 3 / 4 + 150 * textScale;
        return SizedBox(
          height: height + (widget.showDots ? 28 : 0),
          child: Column(
            children: [
              Expanded(child: pages),
              if (widget.showDots) ...[
                const SizedBox(height: PrilaSpace.md),
                PerkDots(count: widget.slides.length, index: _index),
              ],
            ],
          ),
        );
      },
    );
  }
}

class PerkDots extends StatelessWidget {
  const PerkDots({super.key, required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 20 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? c.brandDark : c.borderStrong,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}

class _PerkPage extends StatelessWidget {
  const _PerkPage({required this.slide});
  final StudentPerkSlide slide;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      // Only scrolls on tiny screens / huge text, so nothing ever overflows.
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PerkVisual(slide: slide).prilaEnter(context),
          const SizedBox(height: PrilaSpace.xl),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.headlineSmall,
          ).prilaEnter(context, index: 1),
          const SizedBox(height: PrilaSpace.sm),
          Text(
            slide.subtitle,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// 4:3 flat rounded visual: the admin banner when set, else the built-in card for the slide key.
class PerkVisual extends StatelessWidget {
  const PerkVisual({super.key, required this.slide});
  final StudentPerkSlide slide;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    // Order: admin banner -> bundled Prila-branded illustration -> drawn card (if the SVG cannot load).
    final fallback = _Illustration(perk: slide.key, fallback: _DefaultCard(perk: slide.key));
    final url = slide.imageUrl;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bgSecondary,
            border: Border.all(color: c.borderDefault),
            borderRadius: BorderRadius.circular(20),
          ),
          child: url == null
              ? fallback
              : CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  fadeInDuration: const Duration(milliseconds: 150),
                  placeholder: (_, _) => ColoredBox(color: c.bgSecondary),
                  errorWidget: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}

/// Bundled illustration, recoloured to the Prila palette in separate light and dark files.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.perk, required this.fallback});
  final PerkKey perk;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final mode = Theme.of(context).brightness == Brightness.dark ? 'dark' : 'light';
    return Padding(
      padding: const EdgeInsets.all(PrilaSpace.md),
      child: SvgPicture.asset(
        'assets/images/student_perks/${perk.wire}_$mode.svg',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        placeholderBuilder: (_) => const SizedBox.shrink(),
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _DefaultCard extends StatelessWidget {
  const _DefaultCard({required this.perk});
  final PerkKey perk;

  @override
  Widget build(BuildContext context) {
    // Fixed-size art scaled down to fit, so it can never overflow on small phones or large text.
    return Padding(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 280,
            child: ExcludeSemantics(
              child: switch (perk) {
                PerkKey.freeRide => const _StampCard(),
                PerkKey.commute => const _FareCard(),
                PerkKey.quickVerify => const _IdCard(),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.fill, required this.fg, this.icon});
  final String label;
  final Color fill;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
          // Shrinks instead of overflowing at large text sizes or in longer translations.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: text.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 5-ride stamp card: four completed nodes, the fifth highlighted as the free ride.
class _StampCard extends StatelessWidget {
  const _StampCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;
    const node = 38.0;

    Widget line(bool done) => Expanded(child: Container(height: 3, color: done ? c.brandDark : c.borderStrong));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(PrilaSpace.lg),
          decoration: BoxDecoration(
            color: c.bgPrimary,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.borderDefault),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (var i = 1; i <= 5; i++) ...[
                    if (i > 1) line(i <= 4),
                    Container(
                      width: node,
                      height: node,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i <= 4 ? c.brandDark : c.brandAccentSoft,
                        border: i == 5 ? Border.all(color: c.brandAccent, width: 2.5) : null,
                      ),
                      child: Icon(
                        i <= 4 ? LucideIcons.check : LucideIcons.gift,
                        size: 18,
                        color: i <= 4 ? c.textOnDark : c.brandAccent,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: PrilaSpace.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 1; i <= 5; i++)
                    SizedBox(
                      width: node,
                      child: Text(
                        '$i',
                        textAlign: TextAlign.center,
                        style: text.labelMedium?.copyWith(
                          color: i == 5 ? c.brandAccent : c.textSecondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: PrilaSpace.lg),
        _Pill(label: l10n.perkFreeRidePill, fill: c.pickupGreenSoft, fg: c.pickupGreen),
      ],
    );
  }
}

/// Student fare preview: two-stop route, regular fare struck through, highlighted student fare.
class _FareCard extends StatelessWidget {
  const _FareCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;
    final text = Theme.of(context).textTheme;

    Widget stop(Color dot, String name) => Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
        ),
        const SizedBox(width: PrilaSpace.md),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          stop(c.pickupGreen, l10n.perkRoutePickup),
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 3, bottom: 3),
            child: Container(width: 2, height: 18, color: c.borderStrong),
          ),
          stop(c.dropRed, l10n.perkRouteDrop),
          const SizedBox(height: PrilaSpace.lg),
          Divider(height: 1, color: c.dividerSoft),
          const SizedBox(height: PrilaSpace.lg),
          Row(
            children: [
              Text(
                l10n.perkRegularFare,
                style: text.titleMedium?.copyWith(
                  color: c.textMuted,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: c.textMuted,
                ),
              ),
              const SizedBox(width: PrilaSpace.md),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _Pill(label: l10n.perkStudentFare, fill: c.pickupGreenSoft, fg: c.pickupGreen),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// College ID mockup: avatar frame, text bars and a green Verified pill.
class _IdCard extends StatelessWidget {
  const _IdCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.prilaColors;

    Widget bar(double w, {double h = 10, Color? color}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(color: color ?? c.borderDefault, borderRadius: BorderRadius.circular(999)),
    );

    return Container(
      padding: const EdgeInsets.all(PrilaSpace.lg),
      decoration: BoxDecoration(
        color: c.bgPrimary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.borderDefault),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(110, h: 12, color: c.borderStrong),
          const SizedBox(height: PrilaSpace.lg),
          Row(
            children: [
              Container(
                width: 68,
                height: 78,
                decoration: BoxDecoration(
                  color: c.bgSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.borderStrong),
                ),
                child: Icon(LucideIcons.user, size: 30, color: c.textMuted),
              ),
              const SizedBox(width: PrilaSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(double.infinity, h: 12, color: c.borderStrong),
                    const SizedBox(height: PrilaSpace.md),
                    bar(120),
                    const SizedBox(height: PrilaSpace.sm),
                    bar(90),
                    const SizedBox(height: PrilaSpace.sm),
                    bar(60),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: PrilaSpace.lg),
          Align(
            alignment: Alignment.centerRight,
            child: _Pill(
              label: l10n.perkVerifiedPill,
              fill: c.pickupGreenSoft,
              fg: c.pickupGreen,
              icon: LucideIcons.circleCheck,
            ),
          ),
        ],
      ),
    );
  }
}
