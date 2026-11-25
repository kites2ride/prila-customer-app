import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:customer/core/theme/prila_theme.dart';
import 'package:customer/core/widgets/service_icon.dart';

enum PrilaServiceType {
  bike,
  auto,
  parcel,
  logistics;

  /// Server service types are plain strings; unknown ones return null.
  static PrilaServiceType? tryParse(String? type) {
    for (final t in values) {
      if (t.name == type) return t;
    }
    return null;
  }

  /// Vector fallback, used until the 3D PNG for this service is added.
  String get asset => 'assets/icons/vehicles/$name.svg';

  /// 3D miniature product image (`assets/images/vehicles/<name>.png`).
  String get image => 'assets/images/vehicles/$name.png';
}

/// A service's 3D miniature PNG on a soft neutral rounded tile (no border, no pastel). Falls back
/// to the flat vector when the PNG asset is missing. Shared by Home, Activity and the picker.
class PrilaVehicleIcon extends StatelessWidget {
  const PrilaVehicleIcon({super.key, required this.type, this.boxSize = 48, this.iconSize = 32, this.borderRadius = 14});

  final PrilaServiceType type;
  final double boxSize;
  final double iconSize;
  final double borderRadius;

  /// For callers that only have the server's service-type string. Unknown types get a neutral
  /// tile with the generic navigation glyph instead of a blank box.
  static Widget fromString(String type, {double boxSize = 48, double iconSize = 32, double borderRadius = 14}) {
    final t = PrilaServiceType.tryParse(type);
    if (t != null) return PrilaVehicleIcon(type: t, boxSize: boxSize, iconSize: iconSize, borderRadius: borderRadius);
    return _Fallback(type: type, boxSize: boxSize, iconSize: iconSize, borderRadius: borderRadius);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final imageSize = boxSize * 0.84;
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF242426) : const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Image.asset(
        type.image,
        width: imageSize,
        height: imageSize,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => SvgPicture.asset(type.asset, width: iconSize, height: iconSize, excludeFromSemantics: true),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.type, required this.boxSize, required this.iconSize, required this.borderRadius});
  final String type;
  final double boxSize;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final tint = context.prilaColors.serviceTint(type);
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(color: tint.fill, borderRadius: BorderRadius.circular(borderRadius), border: Border.all(color: tint.border)),
      alignment: Alignment.center,
      child: Icon(serviceIcon(type), size: iconSize * 0.75, color: tint.icon),
    );
  }
}

/// The service's miniature straight on the background, no tile behind it (vehicle picker rows).
class PrilaVehicleImage extends StatelessWidget {
  const PrilaVehicleImage({super.key, required this.type, this.width = 52, this.height = 40});
  final String type;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = PrilaServiceType.tryParse(type);
    if (t == null) return SizedBox(width: width, height: height, child: Icon(serviceIcon(type), color: context.prilaColors.textSecondary));
    return SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        t.image,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => SvgPicture.asset(t.asset, excludeFromSemantics: true),
      ),
    );
  }
}
