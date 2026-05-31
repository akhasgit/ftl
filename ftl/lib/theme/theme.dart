import 'package:flutter/material.dart';
import 'colors.dart';
import 'typography.dart';

class FtlTheme {
  static ThemeData light() {
    final text = FtlTypography.build(FtlColors.textPrimary, FtlColors.textSecondary);
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: FtlColors.accent,
      onPrimary: Colors.white,
      secondary: FtlColors.accent,
      onSecondary: Colors.white,
      error: FtlColors.needsYou,
      onError: Colors.white,
      surface: FtlColors.surface,
      onSurface: FtlColors.textPrimary,
      surfaceContainerHighest: FtlColors.background,
      onSurfaceVariant: FtlColors.textSecondary,
      outline: FtlColors.divider,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FtlColors.background,
      canvasColor: FtlColors.background,
      dividerColor: FtlColors.divider,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: FtlColors.background,
        foregroundColor: FtlColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: FtlColors.surface,
        elevation: 1,
        shadowColor: const Color(0x14000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: FtlColors.accent,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FtlColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: FtlColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: FtlColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FtlColors.accent, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: FtlColors.divider, thickness: 1, space: 1),
    );
  }

  static ThemeData dark() {
    final text = FtlTypography.build(FtlColors.textPrimaryDark, FtlColors.textSecondaryDark);
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: FtlColors.accent,
      onPrimary: Colors.white,
      secondary: FtlColors.accent,
      onSecondary: Colors.white,
      error: FtlColors.needsYou,
      onError: Colors.white,
      surface: FtlColors.surfaceDark,
      onSurface: FtlColors.textPrimaryDark,
      surfaceContainerHighest: FtlColors.backgroundDark,
      onSurfaceVariant: FtlColors.textSecondaryDark,
      outline: FtlColors.dividerDark,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: FtlColors.backgroundDark,
      canvasColor: FtlColors.backgroundDark,
      dividerColor: FtlColors.dividerDark,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: FtlColors.backgroundDark,
        foregroundColor: FtlColors.textPrimaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: FtlColors.surfaceDark,
        elevation: 1,
        shadowColor: const Color(0x33000000),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: FtlColors.accent,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FtlColors.surfaceDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: FtlColors.dividerDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: FtlColors.dividerDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FtlColors.accent, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: FtlColors.dividerDark, thickness: 1, space: 1),
    );
  }
}
