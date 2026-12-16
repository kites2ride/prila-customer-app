import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:customer/core/theme/prila_colors.dart';

/// Layout constants (4/8 grid). Radii follow the design spec — use these, not literals.
abstract final class PrilaSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Screen horizontal padding (20 on onboarding / login).
  static const double screenH = 16;
  static const double screenHWide = 20;
}

abstract final class PrilaRadius {
  static const double chip = 8; // chips, OTP boxes
  static const double input = 12; // inputs, search bars
  static const double button = 14; // buttons
  static const double card = 16; // cards, ride rows
  static const double sheet = 24; // bottom sheet top corners
  static const double pill = 999; // status tags, floating nav
}

class PrilaTheme {
  static const fontFamily = 'PlusJakartaSans';

  static ThemeData light() => _base(Brightness.light, PrilaColors.light);
  static ThemeData dark() => _base(Brightness.dark, PrilaColors.dark);

  /// Every style gets tabular figures so fares, distances, OTPs and ETAs never jump.
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _s(double size, FontWeight w, double ls, Color c, {double? height}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        color: c,
        height: height,
        fontFeatures: _tabular,
      );

  /// The Prila type scale. Every style carries tabular figures (fares, times, OTPs, ratings).
  static TextTheme textTheme(PrilaColors c) => TextTheme(
        // Screen title ("Trip details", "Activity", "Wallet", "Profile"): 28 bold, tight.
        headlineMedium: _s(28, FontWeight.w700, -0.7, c.textPrimary, height: 1.15),
        // Hero / ride title ("Bike Ride with ..."): 23 bold.
        headlineSmall: _s(23, FontWeight.w700, -0.5, c.textPrimary, height: 1.2),
        // Section heading ("Recent places", "Payment methods") and sheet titles: 18 bold.
        titleLarge: _s(18, FontWeight.w700, -0.3, c.textPrimary, height: 1.3),
        // Vehicle name / price: 16 bold.
        titleMedium: _s(16, FontWeight.w700, -0.2, c.textPrimary, height: 1.3),
        // Action / list row title ("No tip added", "No rating", "Where to?"): 15.5 medium.
        titleSmall: _s(15.5, FontWeight.w500, -0.1, c.textPrimary, height: 1.3),
        // Body / street addresses / date & fare metadata: 14 regular.
        bodyLarge: _s(14, FontWeight.w400, 0, c.textPrimary, height: 1.4),
        bodyMedium: _s(14, FontWeight.w400, 0, c.textSecondary, height: 1.4),
        // Captions / subtitles / nav labels: 12 medium.
        bodySmall: _s(12, FontWeight.w500, 0, c.textMuted, height: 1.35),
        // Primary CTA button label: 16 semibold.
        labelLarge: _s(16, FontWeight.w600, -0.2, c.textPrimary),
        // Pill button label ("Receipt", "Invoice", "Rebook"): 14.5 medium.
        labelMedium: _s(14.5, FontWeight.w500, -0.1, c.textPrimary),
        labelSmall: _s(12, FontWeight.w500, 0, c.textMuted),
      );

  static ThemeData _base(Brightness brightness, PrilaColors c) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.brandDark,
      onPrimary: c.textOnDark,
      secondary: c.brandAccent,
      onSecondary: c.textOnDark,
      tertiary: c.pickupGreen,
      onTertiary: c.textOnDark,
      error: c.dropRed,
      onError: const Color(0xFFFFFFFF),
      surface: c.bgPrimary,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.bgPrimary,
      surfaceContainerLow: c.bgElevated,
      surfaceContainer: c.bgSecondary,
      surfaceContainerHigh: c.bgSecondary,
      surfaceContainerHighest: c.bgSecondary,
      outline: c.borderStrong,
      outlineVariant: c.borderDefault,
      shadow: const Color(0x00000000),
      surfaceTint: const Color(0x00000000),
    );
    final text = textTheme(c);
    final dark = brightness == Brightness.dark;
    final r14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(PrilaRadius.button));
    final r12 = BorderRadius.circular(PrilaRadius.input);
    OutlineInputBorder inputBorder(Color color, [double w = 1]) =>
        OutlineInputBorder(borderRadius: r12, borderSide: BorderSide(color: color, width: w));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: text,
      primaryTextTheme: text,
      scaffoldBackgroundColor: c.bgPrimary,
      canvasColor: c.bgPrimary,
      dividerColor: c.borderDefault,
      splashFactory: InkRipple.splashFactory,
      extensions: [c],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      // Native feel per platform (iOS swipe-back, Android predictive back).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgPrimary,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.bgPrimary,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PrilaRadius.card),
          side: BorderSide(color: c.borderDefault),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.borderDefault, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: PrilaSpace.lg, vertical: PrilaSpace.lg),
        hintStyle: text.titleSmall?.copyWith(color: c.textMuted, fontWeight: FontWeight.w400),
        // Dark: the fill alone vanishes into the canvas, so fields get a visible outline.
        border: inputBorder(dark ? c.borderStrong : c.bgSecondary),
        enabledBorder: inputBorder(dark ? c.borderStrong : c.bgSecondary),
        focusedBorder: inputBorder(c.brandAccent, 1.5),
        errorBorder: inputBorder(c.dropRed),
        focusedErrorBorder: inputBorder(c.dropRed, 1.5),
        errorStyle: text.bodySmall?.copyWith(color: c.dropRed),
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: c.brandAccent, selectionHandleColor: c.brandAccent),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.brandDark,
          foregroundColor: c.textOnDark,
          disabledBackgroundColor: dark ? c.borderDefault : c.bgSecondary,
          disabledForegroundColor: dark ? c.textMuted : c.textDisabled,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: r14,
          textStyle: text.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.brandDark,
          foregroundColor: c.textOnDark,
          disabledBackgroundColor: dark ? c.borderDefault : c.bgSecondary,
          disabledForegroundColor: dark ? c.textMuted : c.textDisabled,
          minimumSize: const Size.fromHeight(54),
          elevation: 0,
          shape: r14,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          backgroundColor: c.bgPrimary,
          minimumSize: const Size.fromHeight(54),
          shape: r14,
          side: BorderSide(color: c.borderStrong, width: 1.2),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.brandAccent,
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge?.copyWith(fontSize: 14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: c.textPrimary, minimumSize: const Size(48, 48)),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PrilaRadius.pill)),
        side: BorderSide(color: dark ? c.borderStrong : c.borderDefault),
        backgroundColor: c.bgSecondary,
        selectedColor: c.brandAccentSoft,
        checkmarkColor: c.brandAccent,
        labelStyle: text.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      ),
      switchTheme: SwitchThemeData(
        // Off thumb: in dark mode a light knob on the mid-grey track (a dark knob on a dark track was unreadable).
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFFFFFFFF) : (dark ? c.textMuted : c.bgPrimary)),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.brandAccent : c.borderStrong),
        trackOutlineColor: WidgetStateProperty.all(const Color(0x00000000)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.brandAccent, linearTrackColor: c.bgSecondary),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bgPrimary,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: c.borderStrong,
        dragHandleSize: const Size(40, 4),
        constraints: const BoxConstraints(maxWidth: 640),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(PrilaRadius.sheet)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bgPrimary,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PrilaRadius.sheet),
          side: BorderSide(color: c.borderDefault),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
        constraints: const BoxConstraints(maxWidth: 440),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.brandDark,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.textOnDark),
        elevation: 0,
        shape: r14,
        insetPadding: const EdgeInsets.all(PrilaSpace.lg),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textPrimary,
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodyMedium,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.bgPrimary,
        surfaceTintColor: const Color(0x00000000),
        elevation: 0,
        indicatorColor: c.brandAccentSoft,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.brandAccent : c.textMuted, size: 24),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall?.copyWith(
            color: s.contains(WidgetState.selected) ? c.brandAccent : c.textMuted,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.bgPrimary,
        indicatorColor: c.brandAccentSoft,
        selectedIconTheme: IconThemeData(color: c.brandAccent),
        unselectedIconTheme: IconThemeData(color: c.textMuted),
        selectedLabelTextStyle: text.labelSmall?.copyWith(color: c.brandAccent, fontWeight: FontWeight.w600),
        unselectedLabelTextStyle: text.labelSmall,
      ),
    );
  }
}

extension PrilaColorsX on BuildContext {
  PrilaColors get prilaColors => Theme.of(this).extension<PrilaColors>() ?? PrilaColors.light;
}
