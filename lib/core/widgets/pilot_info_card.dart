import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/prila_card.dart';
import 'package:customer/features/rides/domain/ride_view.dart';
import 'package:customer/l10n/app_localizations.dart';

/// "Who is coming": photo, name, rating and the number plate, big enough to match
/// against the vehicle at the pickup. Never shows the pilot's phone number; a Call button appears only
/// when the page passes [onCall] (server sends `pilotPhone` just until pickup).
class PilotInfoCard extends StatelessWidget {
  const PilotInfoCard({super.key, required this.pilot, this.shakti = false, this.onCall, this.onChat});

  /// `ride.pilot` from the API: {name, vehicleType, vehicleNumber, rating, ratingCount, photoUrl}.
  final Map<String, dynamic> pilot;

  /// Prila Shakthi ride: shows the verified-captain badge right under the pilot's name, where a woman rider
  /// looks first, instead of at the bottom of the sheet.
  final bool shakti;

  /// Dials the pilot. Null hides the button (no phone, or the trip has started).
  final VoidCallback? onCall;

  /// Opens the in-ride chat. Null hides the button (chat switched off, or closed for this ride).
  final VoidCallback? onChat;

  String _vehicleLabel(AppLocalizations l10n, String? type) => switch (type) {
        'bike' => l10n.vehicleBike,
        'auto' => l10n.vehicleAuto,
        'parcel' => l10n.vehicleParcel,
        'logistics' => l10n.vehicleLogistics,
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.prilaColors;
    final text = Theme.of(context).textTheme;
    final name = (pilot['name'] as String?)?.trim();
    final rating = (pilot['rating'] as num?)?.toDouble();
    final plate = formatVehicleNumber(pilot['vehicleNumber'] as String?);
    final vehicle = _vehicleLabel(l10n, pilot['vehicleType'] as String?);

    return PrilaCard(
      child: Semantics(
        container: true,
        label: [l10n.yourPilot, ?name, if (plate.isNotEmpty) plate].join(', '),
        child: Row(
          children: [
            _PilotPhoto(url: pilot['photoUrl'] as String?),
            const SizedBox(width: PrilaSpace.md + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name?.isNotEmpty == true ? name! : l10n.yourPilot,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium,
                        ),
                      ),
                      if (rating != null) ...[
                        const SizedBox(width: 8),
                        Icon(LucideIcons.star, size: 16, color: colors.ratingAmber),
                        const SizedBox(width: 3),
                        Text(rating.toStringAsFixed(1), style: text.titleSmall),
                      ],
                    ],
                  ),
                  if (shakti) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: colors.bgSecondary,
                        borderRadius: BorderRadius.circular(PrilaRadius.pill),
                        border: Border.all(color: colors.borderDefault),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.shieldCheck, size: 14, color: colors.pickupGreen),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.shaktiCaptainBadge,
                              style: text.labelMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (vehicle.isNotEmpty)
                    Text(vehicle, style: text.bodyMedium),
                  if (plate.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _Plate(number: plate),
                  ],
                ],
              ),
            ),
            if (onChat != null) ...[
              const SizedBox(width: PrilaSpace.sm),
              Tooltip(
                message: l10n.chatWithCaptain,
                child: Semantics(
                  button: true,
                  label: l10n.chatWithCaptain,
                  excludeSemantics: true,
                  child: Material(
                    color: colors.bgSecondary,
                    shape: CircleBorder(side: BorderSide(color: colors.borderStrong, width: 1.5)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onChat,
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: Icon(LucideIcons.messageCircle, size: 22, color: colors.textPrimary),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (onCall != null) ...[
              const SizedBox(width: PrilaSpace.sm),
              Tooltip(
                message: l10n.callCaptain,
                child: Semantics(
                  button: true,
                  label: l10n.callCaptain,
                  excludeSemantics: true,
                  child: Material(
                    color: colors.pickupGreen.withValues(alpha: 0.12),
                    shape: CircleBorder(side: BorderSide(color: colors.pickupGreen, width: 1.5)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onCall,
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: Icon(LucideIcons.phone, size: 22, color: colors.pickupGreen),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Number plate: subtle grey pill, hairline border, bold uppercase letters (readable at arm's length).
class _Plate extends StatelessWidget {
  const _Plate({required this.number});
  final String number;

  @override
  Widget build(BuildContext context) {
    final c = context.prilaColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: PrilaSpace.md, vertical: 6),
      decoration: BoxDecoration(
        color: c.bgSecondary,
        borderRadius: BorderRadius.circular(PrilaRadius.chip),
        border: Border.all(color: c.borderDefault),
      ),
      // One line always ("TS 09 AB 1234"): shrink to fit on narrow phones / big text instead of wrapping.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          number.toUpperCase(),
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 1.2),
        ),
      ),
    );
  }
}

/// Keeps the first signed URL for a photo: the link's signature changes on every poll,
/// the photo does not — so we don't re-download or flicker every 2 seconds.
class _PilotPhoto extends StatefulWidget {
  const _PilotPhoto({required this.url});
  final String? url;

  @override
  State<_PilotPhoto> createState() => _PilotPhotoState();
}

class _PilotPhotoState extends State<_PilotPhoto> {
  String? _url;
  String? _identity;

  @override
  void initState() {
    super.initState();
    _url = widget.url;
    _identity = photoIdentity(widget.url);
  }

  @override
  void didUpdateWidget(covariant _PilotPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    final id = photoIdentity(widget.url);
    if (id != _identity) {
      _identity = id;
      _url = widget.url;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.prilaColors;
    final fallback = Icon(LucideIcons.user, color: colors.textSecondary, size: 30);
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.bgSecondary,
      ),
      clipBehavior: Clip.antiAlias,
      child: _url == null
          ? fallback
          : Image.network(
              _url!,
              key: ValueKey(_identity),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (_, child, progress) => progress == null ? child : fallback,
            ),
    );
  }
}
