import 'package:flutter/material.dart';
import 'package:customer/features/rides/domain/trip_format.dart';
import 'package:customer/core/theme/prila_theme.dart';

/// Fare shown as a flat grey pill. Amount only comes from the server (never computed here).
class FareChip extends StatelessWidget {
  const FareChip({super.key, required this.amountPaise, this.label});

  final int amountPaise;
  final String? label;

  String get _inr => inrExact(amountPaise);

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.md + 2, vertical: PrilaSpace.sm),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(PrilaRadius.pill),
        color: c.bgSecondary,
        border: Border.all(color: c.borderDefault),
      ),
      child: Text(
        label == null ? _inr : '$label $_inr',
        style: Theme.of(context).textTheme.titleMedium, // 16 bold, tabular figures
      ),
    );
  }
}
