import 'dart:math' as math;

import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const viewfinder = Color(0xff102e23);
  static const scanMint = Color(0xffb6f3b7);
  static const profileGreen = Color(0xff1a714c);

  /// The bundled display face. Only its bold weight ships with the app, so
  /// every style that uses it is bold; body and UI text use the platform sans
  /// (Roboto on Android, SF on iOS), which covers Polish diacritics.
  static const displayFamily = 'Rubik';

  // Keep controls within thumb reach on phones and forms readable on tablets.
  static EdgeInsets pageInsets(
    BuildContext context, {
    double top = 20,
    double bottom = 28,
    double maxWidth = 640,
  }) {
    final horizontal = math.max(
      20.0,
      (MediaQuery.sizeOf(context).width - maxWidth) / 2,
    );
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
  }

  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors =
        ColorScheme.fromSeed(
          seedColor: const Color(0xff087f5b),
          brightness: brightness,
        ).copyWith(
          primary: dark ? const Color(0xff9de2bd) : const Color(0xff176c48),
          onPrimary: dark ? const Color(0xff093824) : Colors.white,
          primaryContainer: dark
              ? const Color(0xff214a37)
              : const Color(0xffe2f2e7),
          onPrimaryContainer: dark
              ? const Color(0xffc6f4d5)
              : const Color(0xff163c2a),
          surface: dark ? const Color(0xff181e1a) : const Color(0xfff7faf7),
          surfaceContainerLow: dark
              ? const Color(0xff1e2621)
              : const Color(0xffffffff),
          surfaceContainer: dark
              ? const Color(0xff28302a)
              : const Color(0xffedf2ed),
          onSurface: dark ? const Color(0xfff1f2e9) : const Color(0xff152a20),
          onSurfaceVariant: dark
              ? const Color(0xffbcc8bc)
              : const Color(0xff4c5b50),
          outline: dark ? const Color(0xff8b9b90) : const Color(0xff788479),
          outlineVariant: dark
              ? const Color(0xff424f45)
              : const Color(0xffd5e1d8),
        );
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );
    // One type scale: Rubik Bold for headings (title large and up), the
    // platform sans for everything a person reads or taps.
    TextStyle display(double size, double tracking, double height) => TextStyle(
      fontFamily: displayFamily,
      fontWeight: FontWeight.w700,
      fontSize: size,
      letterSpacing: tracking,
      height: height,
      color: colors.onSurface,
    );
    final text = base.textTheme;
    final type = text.copyWith(
      displaySmall: display(34, -1, 1.12),
      headlineLarge: display(32, -0.8, 1.12),
      headlineMedium: display(28, -0.6, 1.15),
      headlineSmall: display(24, -0.4, 1.2),
      titleLarge: display(20, -0.2, 1.25),
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.35,
      ),
      titleSmall: text.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.35,
      ),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.45, letterSpacing: 0.15),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.45, letterSpacing: 0.2),
      bodySmall: text.bodySmall?.copyWith(height: 1.4, letterSpacing: 0.3),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      labelMedium: text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: colors.outline),
    );
    return base.copyWith(
      textTheme: type,
      scaffoldBackgroundColor: colors.surface,
      dividerTheme: DividerThemeData(
        color: colors.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.copyWith(side: BorderSide(color: colors.outlineVariant)),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        titleTextStyle: type.titleLarge?.copyWith(color: colors.onSurface),
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: type.titleLarge,
        contentTextStyle: type.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
        constraints: const BoxConstraints(minWidth: 320, maxWidth: 480),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surfaceContainerLow,
        height: 68,
        indicatorColor: colors.primaryContainer,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStatePropertyAll(type.labelMedium),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: shape,
        selectedColor: colors.primaryContainer,
        checkmarkColor: colors.onPrimaryContainer,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: shape,
          textStyle: type.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          shape: shape,
          textStyle: type.labelLarge,
          side: BorderSide(color: colors.outline),
        ),
      ),
      // Secondary actions sit on a soft green fill instead of bare text, so
      // they read as buttons next to filled and outlined ones.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: shape,
          textStyle: type.labelLarge,
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.primary,
          disabledBackgroundColor: colors.onSurface.withValues(alpha: 0.06),
        ),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: type.bodyLarge?.copyWith(color: colors.onSurface),
        subtitleTextStyle: type.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
        contentTextStyle: type.bodyMedium?.copyWith(
          color: colors.onInverseSurface,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: shape,
          selectedBackgroundColor: colors.primaryContainer,
          selectedForegroundColor: colors.onPrimaryContainer,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
      ),
    );
  }
}
