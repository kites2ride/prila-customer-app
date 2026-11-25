import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:customer/core/widgets/prila_vehicle_icon.dart';

/// One icon per service everywhere (rows, history, search, tracking).
/// Bike = motorcycle, auto = rickshaw (Lucide has neither, so these two use Flutter's built-in
/// glyphs); parcel and logistics stay Lucide. Never a bicycle or a car.
IconData serviceIcon(String type) => switch (type) {
      'bike' => Icons.two_wheeler_rounded,
      'auto' => Icons.electric_rickshaw_rounded,
      'parcel' => LucideIcons.package,
      'logistics' => LucideIcons.truck,
      _ => LucideIcons.navigation,
    };

/// Service tile: solid pastel fill, crisp 1px border and the flat vector vehicle (no gradient).
/// Thin wrapper over [PrilaVehicleIcon] for callers that hold the server's type string.
class ServiceBadge extends StatelessWidget {
  const ServiceBadge({super.key, required this.type, this.size = 48, this.radius = 14});
  final String type;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) =>
      PrilaVehicleIcon.fromString(type, boxSize: size, iconSize: size * 0.68, borderRadius: radius);
}

/// Trip indicator: solid circle = pickup (green), solid square = drop (red). Never map pins.
class TripDot extends StatelessWidget {
  const TripDot({super.key, required this.color, this.size = 10, this.square = false});
  final Color color;
  final double size;
  final bool square;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(2) : null,
      ),
    );
  }
}
