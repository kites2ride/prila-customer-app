import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/motion/prila_motion.dart';
import 'package:customer/core/theme/prila_colors.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/core/widgets/success_check.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/domain/rating_tags.dart';
import 'package:customer/l10n/app_localizations.dart';

/// How long the "Thanks for rating!" stays before the rider is taken home.
const rateThanksHold = Duration(milliseconds: 900);

class RateRidePage extends ConsumerStatefulWidget {
  const RateRidePage({super.key, required this.rideId});
  final String rideId;

  @override
  ConsumerState<RateRidePage> createState() => _RateRidePageState();
}

class _RateRidePageState extends ConsumerState<RateRidePage> {
  var _rating = 5;
  var _tags = <String>{};
  var _busy = false;

  /// Set once the rating is saved: the page shows a short thank-you, then goes home.
  var _thanked = false;

  /// The star currently "popping" (scaled up); cleared when its scale-up ends.
  int? _popStar;

  Future<void> _submit() async {
    if (_busy || _thanked) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(rideRepositoryProvider)
          .rate(widget.rideId, _rating, _tags.toList());
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is AppFailure ? e.message : e.toString())),
      );
      return;
    }
    if (!mounted) return;
    // Stay "busy" so the form can't be submitted again while the thank-you shows.
    setState(() => _thanked = true);
    await Future<void>.delayed(rateThanksHold);
    if (mounted) context.go('/home');
  }

  void _setRating(int n) {
    HapticFeedback.selectionClick();
    setState(() {
      _rating = n;
      _tags = keepApplicableTags(_tags, n);
      if (!PrilaMotion.reduced(context)) _popStar = n;
    });
  }

  String _label(AppLocalizations l10n, String tag) => switch (tag) {
    'polite' => l10n.ratingTagPolite,
    'safe' => l10n.ratingTagSafe,
    'on_time' => l10n.ratingTagOnTime,
    'clean_vehicle' => l10n.ratingTagClean,
    'knew_route' => l10n.ratingTagKnewRoute,
    'rude' => l10n.ratingTagRude,
    'unsafe_driving' => l10n.ratingTagUnsafe,
    'asked_extra_money' => l10n.ratingTagExtraMoney,
    'late' => l10n.ratingTagLate,
    'dirty_vehicle' => l10n.ratingTagDirty,
    'wrong_route' => l10n.ratingTagWrongRoute,
    _ => tag.replaceAll('_', ' '),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final good = isPositiveRating(_rating);
    final reduced = PrilaMotion.reduced(context);
    final body = _thanked
        ? _ThanksView(
            key: const ValueKey('rate-thanks'),
            message: l10n.ratingThanks,
          )
        : _form(context, l10n, colors, text, good);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.rateRide)),
      body: reduced
          ? body
          : AnimatedSwitcher(
              duration: PrilaMotion.normal,
              switchInCurve: PrilaMotion.curve,
              switchOutCurve: PrilaMotion.curve,
              child: body,
            ),
    );
  }

  Widget _form(
    BuildContext context,
    AppLocalizations l10n,
    PrilaColors colors,
    TextTheme text,
    bool good,
  ) {
    return PrilaFormLayout(
      key: const ValueKey('rate-form'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      bottom: PrilaButton(
        label: l10n.submitRating,
        onPressed: _busy ? null : _submit,
        loading: _busy,
      ),
      children: [
        Text(l10n.howWasRide, style: text.headlineSmall),
        const SizedBox(height: 20),
        Center(
          child: Semantics(
            container: true,
            label: '$_rating / 5',
            child: Wrap(
              alignment: WrapAlignment.center,
              children: List.generate(5, (i) {
                final n = i + 1;
                return IconButton(
                  onPressed: () => _setRating(n),
                  constraints: const BoxConstraints(
                    minWidth: 52,
                    minHeight: 52,
                  ),
                  // Small pop on the tapped star: scales up, then settles back when the scale-up ends.
                  icon: AnimatedScale(
                    scale: _popStar == n ? 1.18 : 1,
                    duration: PrilaMotion.fast,
                    curve: PrilaMotion.curve,
                    onEnd: () {
                      if (mounted && _popStar == n) {
                        setState(() => _popStar = null);
                      }
                    },
                    child: Icon(
                      LucideIcons.star,
                      color: n <= _rating
                          ? colors.ratingAmber
                          : colors.borderStrong,
                      size: 40,
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          good ? l10n.ratingWhatWentWell : l10n.ratingWhatWentWrong,
          style: text.titleSmall,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in ratingTagsFor(_rating))
              FilterChip(
                label: Text(_label(l10n, t)),
                selected: _tags.contains(t),
                onSelected: (v) => setState(() {
                  _tags = {..._tags};
                  v ? _tags.add(t) : _tags.remove(t);
                }),
              ),
          ],
        ),
      ],
    );
  }
}

/// Brief "Thanks for rating!" with the flat success tick, shown before going home.
class _ThanksView extends StatelessWidget {
  const _ThanksView({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PrilaSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SuccessCheck(),
            const SizedBox(height: PrilaSpace.lg),
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
