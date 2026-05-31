import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FtlTypography {
  static TextTheme build(Color primary, Color secondary) {
    final serif = GoogleFonts.fraunces;
    final sans = GoogleFonts.inter;

    return TextTheme(
      displayLarge: serif(textStyle: TextStyle(fontSize: 40, fontWeight: FontWeight.w500, color: primary, height: 1.15)),
      displayMedium: serif(textStyle: TextStyle(fontSize: 32, fontWeight: FontWeight.w500, color: primary, height: 1.2)),
      headlineLarge: serif(textStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.w500, color: primary, height: 1.25)),
      headlineMedium: serif(textStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w500, color: primary, height: 1.3)),
      headlineSmall: serif(textStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: primary, height: 1.35)),
      titleLarge: serif(textStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: primary, height: 1.3)),
      titleMedium: sans(textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: primary, height: 1.4)),
      titleSmall: sans(textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary, height: 1.4)),
      bodyLarge: sans(textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: primary, height: 1.55)),
      bodyMedium: sans(textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: primary, height: 1.55)),
      bodySmall: sans(textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: secondary, height: 1.5)),
      labelLarge: sans(textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primary, letterSpacing: 0.2)),
      labelMedium: sans(textStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: secondary, letterSpacing: 0.4)),
      labelSmall: sans(textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: secondary, letterSpacing: 0.5)),
    );
  }
}
