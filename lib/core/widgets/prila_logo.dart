import 'package:flutter/material.dart';

/// The ONLY way to show the Prila logo. Official artwork only (3-swoosh mark +
/// italic `prila` with gradient `i` + optional tagline); never redraw it with
/// text, `RichText` or `CustomPaint`. Masters + generator: `docs/brand/`.
///
/// The artwork's own gradient is exempt from the "no gradients" UI rule; every
/// surface around it stays flat.
enum PrilaLogoVariant { full, compact, mark }

class PrilaLogo extends StatelessWidget {
  /// Stacked mark + `prila` + "Your Ride to Freedom". Splash, login hero.
  /// Sized by [width] (default 240).
  const PrilaLogo.full({super.key, double width = 240, this.onDark})
      : variant = PrilaLogoVariant.full,
        _extent = width;

  /// Horizontal mark + `prila`, no tagline. App bars (24-28 dp). Sized by [height].
  const PrilaLogo.compact({super.key, double height = 28, this.onDark})
      : variant = PrilaLogoVariant.compact,
        _extent = height;

  /// 3-swoosh icon only. Badges, avatars, compact headers. Sized by [size].
  const PrilaLogo.mark({super.key, double size = 40})
      : variant = PrilaLogoVariant.mark,
        onDark = null,
        _extent = size;

  final PrilaLogoVariant variant;
  final double _extent;

  /// Force the dark-surface artwork (white text) or the light-surface artwork
  /// (dark text). Null follows `Theme.of(context).brightness`.
  final bool? onDark;

  static const semanticName = 'Prila';

  static const _dir = 'assets/brand/';

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    final tone = dark ? 'dark' : 'light';
    switch (variant) {
      case PrilaLogoVariant.full:
        return _image('${_dir}prila-logo-full-$tone.png', width: _extent);
      case PrilaLogoVariant.compact:
        return _image('${_dir}prila-logo-compact-$tone.png', height: _extent);
      case PrilaLogoVariant.mark:
        return _image('${_dir}prila-mark.png', width: _extent, height: _extent, label: false);
    }
  }

  Widget _image(String asset, {double? width, double? height, bool label = true}) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: label ? semanticName : null,
      excludeFromSemantics: !label,
    );
  }
}
