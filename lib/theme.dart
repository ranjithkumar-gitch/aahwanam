import 'package:flutter/material.dart';

/// Dark, gold-accented palette built around the hotel's maroon and purple.
abstract final class AppColors {
  static const maroonDeep = Color(0xFF3E0A05);
  static const night = Color(0xFF14060A);
  static const maroon = Color(0xFF74140A);
  static const purple = Color(0xFF571A6E);
  static const teal = Color(0xFF033A46);
  static const gold = Color(0xFFE6C27A);
  static const goldDeep = Color(0xFFB88A2B);
  static const cream = Color(0xFFFBE9A5);

  // Sampled from "Menu - Non Veg Final.pdf".
  static const brochureMaroon = Color(0xFF731207);
  static const brochurePurple = Color(0xFF581B70);
  static const brochurePaper = Color(0xFFDDD6CA);
  static const brochureInk = Color(0xFF1E1C1A);
}

/// Large headings on the login and home screens. It has no ₹ sign.
const displayStyle = TextStyle(fontFamily: 'Marcellus', height: 1.15);

/// The printed brochure's look: maroon on warm paper.
ThemeData buildBrochureTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.brochureMaroon)
      .copyWith(
        primary: AppColors.brochureMaroon,
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: AppColors.brochureInk,
        // Dialogs and the date picker.
        surfaceContainerHigh: const Color(0xFFF6F3EE),
      );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Rubik',
    scaffoldBackgroundColor: AppColors.brochurePaper,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.brochureMaroon,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    // Ruled lines, like the brochure's booking form.
    inputDecorationTheme: const InputDecorationTheme(
      labelStyle: TextStyle(color: AppColors.brochureInk),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.brochureInk),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.brochureMaroon, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(
          fontFamily: 'Rubik',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.brochureMaroon,
        selectedForegroundColor: Colors.white,
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.brochureMaroon,
      checkmarkColor: Colors.white,
    ),
  );
}

ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.gold,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppColors.gold,
        onPrimary: AppColors.night,
        secondary: AppColors.cream,
        surface: const Color(0xFF2A1015),
        surfaceContainerHigh: const Color(0xFF32151B),
        onSurface: const Color(0xFFFBF5EE),
        onSurfaceVariant: const Color(0xFFDCCFC6),
        error: const Color(0xFFFFB4A9),
      );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Rubik',
    scaffoldBackgroundColor: AppColors.night,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white.withValues(alpha: 0.06),
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      shape: Border(
        bottom: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.08),
      border: border(Colors.white38),
      enabledBorder: border(Colors.white38),
      focusedBorder: border(AppColors.gold, 2),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(
          fontFamily: 'Rubik',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    checkboxTheme: const CheckboxThemeData(
      side: BorderSide(color: Colors.white70, width: 1.5),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.08),
      selectedColor: AppColors.gold,
      checkmarkColor: AppColors.night,
      side: BorderSide(color: Colors.white.withValues(alpha: 0.22)),
      shape: const StadiumBorder(),
    ),
  );
}
