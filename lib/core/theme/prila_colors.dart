import 'package:flutter/material.dart';

/// Accent colour of the Android status-bar notification icon (a plugin needs a plain Color, not a theme token).
const kNotificationAccent = Color(0xFF6D28D9);

/// Prila design tokens — the ONLY place colours are defined.
///
/// Rules (see docs/UI_REFERENCE.md): 85% crisp neutral surfaces · 10% deep charcoal (text + primary
/// buttons) · 5% brand accent. No gradients. Flat cards separated by background contrast and 1px
/// borders; soft shadow only for widgets floating over the live map.
///
/// Dark mode keeps the same roles: the primary action surface ([brandDark]) becomes light and
/// [textOnDark] becomes dark, so a button is always "high-contrast fill + inverse label".
@immutable
class PrilaColors extends ThemeExtension<PrilaColors> {
  const PrilaColors({
    required this.brandDark,
    required this.brandAccent,
    required this.brandAccentSoft,
    required this.bgPrimary,
    required this.bgSecondary,
    required this.bgElevated,
    required this.bgScreen,
    required this.dividerSoft,
    required this.borderNav,
    required this.borderDefault,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.textOnDark,
    required this.textOnAccent,
    required this.obsidian,
    required this.onObsidian,
    required this.onObsidianMuted,
    required this.onObsidianSoft,
    required this.obsidianChip,
    required this.navCapsule,
    required this.navCapsuleBorder,
    required this.navPill,
    required this.navInactive,
    required this.onNav,
    required this.serviceTints,
    required this.textOnDarkMuted,
    required this.pickupGreen,
    required this.pickupGreenSoft,
    required this.dropRed,
    required this.dropRedSoft,
    required this.warnSoft,
    required this.warnAccent,
    required this.ratingAmber,
    required this.requiredAmber,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  /// Dark canvas used by the splash screen. Must equal the native launch-screen colour.
  static const _lightTints = <String, ({Color fill, Color border, Color icon})>{
    'bike': (
      fill: Color(0xFFE0F2FE),
      border: Color(0xFFBAE6FD),
      icon: Color(0xFF0284C7),
    ),
    'auto': (
      fill: Color(0xFFFEF3C7),
      border: Color(0xFFFDE68A),
      icon: Color(0xFFD97706),
    ),
    'parcel': (
      fill: Color(0xFFFCE7F3),
      border: Color(0xFFFBCFE8),
      icon: Color(0xFFDB2777),
    ),
    'logistics': (
      fill: Color(0xFFDCFCE7),
      border: Color(0xFFBBF7D0),
      icon: Color(0xFF16A34A),
    ),
    // general-purpose pastel badges (Wallet / Account)
    'sky': (
      fill: Color(0xFFE0F2FE),
      border: Color(0xFFBAE6FD),
      icon: Color(0xFF0284C7),
    ),
    'amber': (
      fill: Color(0xFFFEF3C7),
      border: Color(0xFFFDE68A),
      icon: Color(0xFFD97706),
    ),
    'pink': (
      fill: Color(0xFFFCE7F3),
      border: Color(0xFFFBCFE8),
      icon: Color(0xFFDB2777),
    ),
    'green': (
      fill: Color(0xFFDCFCE7),
      border: Color(0xFFBBF7D0),
      icon: Color(0xFF16A34A),
    ),
    'violet': (
      fill: Color(0xFFF5F3FF),
      border: Color(0xFFDDD6FE),
      icon: Color(0xFF6D28D9),
    ),
    'rose': (
      fill: Color(0xFFFFE4E6),
      border: Color(0xFFFECDD3),
      icon: Color(0xFFE11D48),
    ),
    'slate': (
      fill: Color(0xFFF4F6F8),
      border: Color(0xFFE5E7EB),
      icon: Color(0xFF0F172A),
    ),
  };
  static const _darkTints = <String, ({Color fill, Color border, Color icon})>{
    'bike': (
      fill: Color(0xFF0C2A3D),
      border: Color(0xFF155E75),
      icon: Color(0xFF7DD3FC),
    ),
    'auto': (
      fill: Color(0xFF3A2A0A),
      border: Color(0xFF854D0E),
      icon: Color(0xFFFCD34D),
    ),
    'parcel': (
      fill: Color(0xFF3A1428),
      border: Color(0xFF9D174D),
      icon: Color(0xFFF9A8D4),
    ),
    'logistics': (
      fill: Color(0xFF0F2E1B),
      border: Color(0xFF166534),
      icon: Color(0xFF86EFAC),
    ),
    'sky': (
      fill: Color(0xFF0C2A3D),
      border: Color(0xFF155E75),
      icon: Color(0xFF7DD3FC),
    ),
    'amber': (
      fill: Color(0xFF3A2A0A),
      border: Color(0xFF854D0E),
      icon: Color(0xFFFCD34D),
    ),
    'pink': (
      fill: Color(0xFF3A1428),
      border: Color(0xFF9D174D),
      icon: Color(0xFFF9A8D4),
    ),
    'green': (
      fill: Color(0xFF0F2E1B),
      border: Color(0xFF166534),
      icon: Color(0xFF86EFAC),
    ),
    'violet': (
      fill: Color(0xFF241638),
      border: Color(0xFF5B21B6),
      icon: Color(0xFFC4B5FD),
    ),
    'rose': (
      fill: Color(0xFF3A1520),
      border: Color(0xFF9F1239),
      icon: Color(0xFFFDA4AF),
    ),
    'slate': (
      fill: Color(0xFF1E293B),
      border: Color(0xFF334155),
      icon: Color(0xFFF8FAFC),
    ),
  };

  /// Tile colours for a service type (neutral grey for unknown types).
  ({Color fill, Color border, Color icon}) serviceTint(String type) =>
      serviceTints[type] ??
      (fill: bgSecondary, border: borderDefault, icon: textSecondary);

  /// Soft drop shadow under the floating bottom-nav capsule (black 20%, blur 20, offset 0,8).
  List<BoxShadow> get navShadow => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.20),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];

  /// Barely-there lift for the Home service cards (black 3%, blur 8, offset 0,2).
  List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.03),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static const splashCanvas = Color(0xFF000000);

  // Brand & action
  final Color brandDark;
  final Color brandAccent;
  final Color brandAccentSoft;

  // Surfaces & borders
  final Color bgPrimary;
  final Color bgSecondary;
  final Color bgElevated;

  /// Scaffold colour of the tab screens (Home / Rides / Account): white cards pop on it.
  final Color bgScreen;

  /// Very light inset divider inside grouped cards.
  final Color dividerSoft;

  /// 1px top divider of the bottom navigation bar.
  final Color borderNav;
  final Color borderDefault;
  final Color borderStrong;

  // Text hierarchy
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textDisabled;
  final Color textOnDark;

  /// Label colour on a `brandAccent` fill (white in light mode).
  final Color textOnAccent;

  // Dark "visual anchor" card (Prila Credits): obsidian in both themes, light text on it.
  final Color obsidian;
  final Color onObsidian;
  final Color onObsidianMuted;
  final Color onObsidianSoft;
  final Color obsidianChip;

  // Floating capsule bottom navigation (obsidian bar, violet active pill, slate inactive).
  final Color navCapsule;
  final Color navCapsuleBorder;
  final Color navPill;
  final Color navInactive;
  final Color onNav;

  /// Solid pastel tile per service (fill + 1px border + saturated icon). No gradients.
  final Map<String, ({Color fill, Color border, Color icon})> serviceTints;
  final Color textOnDarkMuted;

  // Semantic & map
  final Color pickupGreen;
  final Color pickupGreenSoft;
  final Color dropRed;
  final Color dropRedSoft;
  final Color warnSoft; // amber warning fill (location off chip)
  final Color warnAccent;
  final Color ratingAmber;

  /// Warm burnt amber for "Required" values on the Profile screen.
  final Color requiredAmber;

  // Loading skeleton (pulses between the two; no gradient)
  final Color shimmerBase;
  final Color shimmerHighlight;

  /// Soft shadow reserved for widgets floating directly over the live map ("Where to?" bar,
  /// re-centre button, map cards). Never use on normal cards.
  List<BoxShadow> get floatingShadow => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  /// Upward shadow for a sticky footer that sits on top of scrolling content (booking footer).
  List<BoxShadow> get footerShadow => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.08),
      blurRadius: 16,
      offset: const Offset(0, -4),
    ),
  ];

  /// Very subtle lift for the home search bar (black 5%, blur 12, offset 0,3).
  List<BoxShadow> get searchShadow => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.05),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];

  /// Base colour of the floating shadow (black in light mode; none needed in dark).
  Color get shadowColor => const Color(0xFF000000);

  static const light = PrilaColors(
    brandDark: Color(0xFF0F172A),
    // Prila purple (matches the logo). One hex to change if the brand colour moves.
    brandAccent: Color(0xFF6D28D9),
    brandAccentSoft: Color(0xFFF5F3FF),
    bgPrimary: Color(0xFFFFFFFF),
    bgSecondary: Color(0xFFF4F6F8),
    bgElevated: Color(0xFFF8FAFC),
    bgScreen: Color(0xFFF6F7F9),
    dividerSoft: Color(0xFFF1F5F9),
    borderNav: Color(0xFFE5E7EB),
    borderDefault: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF64748B),
    textDisabled: Color(0xFF94A3B8),
    textOnDark: Color(0xFFFFFFFF),
    textOnAccent: Color(0xFFFFFFFF),
    obsidian: Color(0xFF0F172A),
    onObsidian: Color(0xFFFFFFFF),
    onObsidianMuted: Color(0xFFCBD5E1),
    onObsidianSoft: Color(0xFFE2E8F0),
    obsidianChip: Color(0x1AFFFFFF),
    navCapsule: Color(0xFF0F172A),
    navCapsuleBorder: Color(0x14FFFFFF),
    navPill: Color(0xFF6D28D9),
    navInactive: Color(0xFF94A3B8),
    onNav: Color(0xFFFFFFFF),
    serviceTints: _lightTints,
    textOnDarkMuted: Color(0xFFCBD5E1),
    pickupGreen: Color(0xFF16A34A),
    pickupGreenSoft: Color(0xFFDCFCE7),
    dropRed: Color(0xFFE11D48),
    dropRedSoft: Color(0xFFFFE4E6),
    warnSoft: Color(0xFFFEF3C7),
    warnAccent: Color(0xFFB45309),
    ratingAmber: Color(0xFFF59E0B),
    requiredAmber: Color(0xFFB45309),
    shimmerBase: Color(0xFFE2E8F0),
    shimmerHighlight: Color(0xFFF4F6F8),
  );

  static const dark = PrilaColors(
    brandDark: Color(0xFFF8FAFC),
    brandAccent: Color(0xFFA66BFF),
    brandAccentSoft: Color(0xFF241638),
    bgPrimary: Color(0xFF0B1220),
    bgSecondary: Color(0xFF131C2E),
    bgElevated: Color(0xFF0F182A),
    bgScreen: Color(0xFF080E1A),
    dividerSoft: Color(0xFF172033),
    borderNav: Color(0xFF1E293B),
    borderDefault: Color(0xFF1E293B),
    // 475569 (was 334155): input outlines, unselected chips and radio rings were nearly invisible on the dark canvas.
    borderStrong: Color(0xFF475569),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    textDisabled: Color(0xFF64748B),
    textOnDark: Color(0xFF0F172A),
    textOnAccent: Color(0xFF0B1220),
    obsidian: Color(0xFF162033),
    onObsidian: Color(0xFFFFFFFF),
    onObsidianMuted: Color(0xFFCBD5E1),
    onObsidianSoft: Color(0xFFE2E8F0),
    obsidianChip: Color(0x1AFFFFFF),
    navCapsule: Color(0xFF162033),
    navCapsuleBorder: Color(0x14FFFFFF),
    navPill: Color(0xFF6D28D9),
    navInactive: Color(0xFF94A3B8),
    onNav: Color(0xFFFFFFFF),
    serviceTints: _darkTints,
    textOnDarkMuted: Color(0xFF475569),
    pickupGreen: Color(0xFF22C55E),
    pickupGreenSoft: Color(0xFF12301E),
    dropRed: Color(0xFFFB7185),
    dropRedSoft: Color(0xFF3A1520),
    warnSoft: Color(0x33F59E0B),
    warnAccent: Color(0xFFFBBF24),
    ratingAmber: Color(0xFFF59E0B),
    requiredAmber: Color(0xFFFBBF24),
    shimmerBase: Color(0xFF1E293B),
    shimmerHighlight: Color(0xFF131C2E),
  );

  @override
  PrilaColors copyWith({
    Color? brandDark,
    Color? brandAccent,
    Color? brandAccentSoft,
    Color? bgPrimary,
    Color? bgSecondary,
    Color? bgElevated,
    Color? bgScreen,
    Color? dividerSoft,
    Color? borderNav,
    Color? borderDefault,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textDisabled,
    Color? textOnDark,
    Color? textOnAccent,
    Color? obsidian,
    Color? onObsidian,
    Color? onObsidianMuted,
    Color? onObsidianSoft,
    Color? obsidianChip,
    Color? navCapsule,
    Color? navCapsuleBorder,
    Color? navPill,
    Color? navInactive,
    Color? onNav,
    Map<String, ({Color fill, Color border, Color icon})>? serviceTints,
    Color? textOnDarkMuted,
    Color? pickupGreen,
    Color? pickupGreenSoft,
    Color? dropRed,
    Color? dropRedSoft,
    Color? warnSoft,
    Color? warnAccent,
    Color? ratingAmber,
    Color? requiredAmber,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return PrilaColors(
      brandDark: brandDark ?? this.brandDark,
      brandAccent: brandAccent ?? this.brandAccent,
      brandAccentSoft: brandAccentSoft ?? this.brandAccentSoft,
      bgPrimary: bgPrimary ?? this.bgPrimary,
      bgSecondary: bgSecondary ?? this.bgSecondary,
      bgElevated: bgElevated ?? this.bgElevated,
      bgScreen: bgScreen ?? this.bgScreen,
      dividerSoft: dividerSoft ?? this.dividerSoft,
      borderNav: borderNav ?? this.borderNav,
      borderDefault: borderDefault ?? this.borderDefault,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textDisabled: textDisabled ?? this.textDisabled,
      textOnDark: textOnDark ?? this.textOnDark,
      textOnAccent: textOnAccent ?? this.textOnAccent,
      obsidian: obsidian ?? this.obsidian,
      onObsidian: onObsidian ?? this.onObsidian,
      onObsidianMuted: onObsidianMuted ?? this.onObsidianMuted,
      onObsidianSoft: onObsidianSoft ?? this.onObsidianSoft,
      obsidianChip: obsidianChip ?? this.obsidianChip,
      navCapsule: navCapsule ?? this.navCapsule,
      navCapsuleBorder: navCapsuleBorder ?? this.navCapsuleBorder,
      navPill: navPill ?? this.navPill,
      navInactive: navInactive ?? this.navInactive,
      onNav: onNav ?? this.onNav,
      serviceTints: serviceTints ?? this.serviceTints,
      textOnDarkMuted: textOnDarkMuted ?? this.textOnDarkMuted,
      pickupGreen: pickupGreen ?? this.pickupGreen,
      pickupGreenSoft: pickupGreenSoft ?? this.pickupGreenSoft,
      dropRed: dropRed ?? this.dropRed,
      dropRedSoft: dropRedSoft ?? this.dropRedSoft,
      warnSoft: warnSoft ?? this.warnSoft,
      warnAccent: warnAccent ?? this.warnAccent,
      ratingAmber: ratingAmber ?? this.ratingAmber,
      requiredAmber: requiredAmber ?? this.requiredAmber,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  PrilaColors lerp(ThemeExtension<PrilaColors>? other, double t) {
    if (other is! PrilaColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return PrilaColors(
      brandDark: l(brandDark, other.brandDark),
      brandAccent: l(brandAccent, other.brandAccent),
      brandAccentSoft: l(brandAccentSoft, other.brandAccentSoft),
      bgPrimary: l(bgPrimary, other.bgPrimary),
      bgSecondary: l(bgSecondary, other.bgSecondary),
      bgElevated: l(bgElevated, other.bgElevated),
      bgScreen: l(bgScreen, other.bgScreen),
      dividerSoft: l(dividerSoft, other.dividerSoft),
      borderNav: l(borderNav, other.borderNav),
      borderDefault: l(borderDefault, other.borderDefault),
      borderStrong: l(borderStrong, other.borderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textMuted: l(textMuted, other.textMuted),
      textDisabled: l(textDisabled, other.textDisabled),
      textOnDark: l(textOnDark, other.textOnDark),
      textOnAccent: l(textOnAccent, other.textOnAccent),
      obsidian: l(obsidian, other.obsidian),
      onObsidian: l(onObsidian, other.onObsidian),
      onObsidianMuted: l(onObsidianMuted, other.onObsidianMuted),
      onObsidianSoft: l(onObsidianSoft, other.onObsidianSoft),
      obsidianChip: l(obsidianChip, other.obsidianChip),
      navCapsule: l(navCapsule, other.navCapsule),
      navCapsuleBorder: l(navCapsuleBorder, other.navCapsuleBorder),
      navPill: l(navPill, other.navPill),
      navInactive: l(navInactive, other.navInactive),
      onNav: l(onNav, other.onNav),
      serviceTints: t < 0.5 ? serviceTints : other.serviceTints,
      textOnDarkMuted: l(textOnDarkMuted, other.textOnDarkMuted),
      pickupGreen: l(pickupGreen, other.pickupGreen),
      pickupGreenSoft: l(pickupGreenSoft, other.pickupGreenSoft),
      dropRed: l(dropRed, other.dropRed),
      dropRedSoft: l(dropRedSoft, other.dropRedSoft),
      warnSoft: l(warnSoft, other.warnSoft),
      warnAccent: l(warnAccent, other.warnAccent),
      ratingAmber: l(ratingAmber, other.ratingAmber),
      requiredAmber: l(requiredAmber, other.requiredAmber),
      shimmerBase: l(shimmerBase, other.shimmerBase),
      shimmerHighlight: l(shimmerHighlight, other.shimmerHighlight),
    );
  }
}
