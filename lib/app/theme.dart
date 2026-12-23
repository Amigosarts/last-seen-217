import 'package:material_ui/material_ui.dart';

/// Color tokens defined in GAME_SPEC.md Section 6.
/// Mood: a bedroom at 2 AM, lit by a phone.
abstract final class PebbleColors {
  static const Color night = Color(0xFF0E1220);
  static const Color slate = Color(0xFF1B2236);
  static const Color lamp = Color(0xFFFFB45C);
  static const Color mist = Color(0xFFC9D1E6);
  static const Color rain = Color(0xFF6F7FA8);

  // Subtle structural tints derived from the five spec colors.
  static const Color nightDeep = Color(0xFF090C16);
  static const Color slateSoft = Color(0xFF232B44);
  static const Color hairline = Color(0x286F7FA8);
  static const Color lampDim = Color(0x24FFB45C);
  static const Color lampText = Color(0xFF141824);
}

ThemeData buildPebbleTheme() {
  const colorScheme = ColorScheme.dark(
    primary: PebbleColors.lamp,
    onPrimary: PebbleColors.lampText,
    secondary: PebbleColors.rain,
    onSecondary: PebbleColors.night,
    surface: PebbleColors.night,
    onSurface: PebbleColors.mist,
    surfaceContainerLowest: PebbleColors.nightDeep,
    surfaceContainerLow: PebbleColors.night,
    surfaceContainer: PebbleColors.slate,
    surfaceContainerHigh: PebbleColors.slateSoft,
    outline: PebbleColors.rain,
    outlineVariant: PebbleColors.hairline,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: PebbleColors.night,
    fontFamily: 'Nunito',
    splashFactory: InkSparkle.splashFactory,
  );

  final textTheme = base.textTheme.apply(
    fontFamily: 'Nunito',
    bodyColor: PebbleColors.mist,
    displayColor: PebbleColors.mist,
  );

  return base.copyWith(
    textTheme: textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        fontSize: 64,
        fontWeight: FontWeight.w300,
        letterSpacing: -1.5,
        height: 1.05,
        color: PebbleColors.mist,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: PebbleColors.mist,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: PebbleColors.mist,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: PebbleColors.mist,
      ),
      bodyLarge: textTheme.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: PebbleColors.mist,
      ),
      bodyMedium: textTheme.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: PebbleColors.mist,
      ),
      labelLarge: textTheme.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: PebbleColors.mist,
      ),
      labelMedium: textTheme.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: PebbleColors.rain,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: PebbleColors.mist,
      centerTitle: false,
    ),
    iconTheme: const IconThemeData(color: PebbleColors.mist),
    dividerTheme: const DividerThemeData(
      color: PebbleColors.hairline,
      thickness: 1,
      space: 1,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: PebbleColors.slate,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}
