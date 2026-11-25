import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:customer/core/errors/app_failure.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/layout/responsive.dart';
import 'package:customer/core/widgets/prila_button.dart';
import 'package:customer/features/rides/data/ride_repository.dart';
import 'package:customer/features/rides/domain/rating_tags.dart';
import 'package:customer/l10n/app_localizations.dart';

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

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(rideRepositoryProvider)
          .rate(widget.rideId, _rating, _tags.toList());
      if (mounted) context.go('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is AppFailure ? e.message : e.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setRating(int n) => setState(() {
    _rating = n;
    _tags = keepApplicableTags(_tags, n);
  });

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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.rateRide)),
      body: PrilaFormLayout(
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
                    icon: Icon(
                      LucideIcons.star,
                      color: n <= _rating
                          ? colors.ratingAmber
                          : colors.borderStrong,
                      size: 40,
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
      ),
    );
  }
}
