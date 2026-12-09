import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography tokens matching Red Hat Text, Instrument Sans, and Spline Sans Mono.
class AppTypography {
  AppTypography._();

  static TextStyle displayLg({Color color = AppColors.primary}) =>
      GoogleFonts.redHatText(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 42 / 36,
        letterSpacing: -0.5,
        color: color,
      );

  static TextStyle displayLgMobile({Color color = AppColors.primary}) =>
      GoogleFonts.redHatText(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 34 / 28,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle headlineLg({Color color = AppColors.brandNavy}) =>
      GoogleFonts.redHatText(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: -0.25,
        color: color,
      );

  static TextStyle headlineMd({Color color = AppColors.brandNavy}) =>
      GoogleFonts.redHatText(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 26 / 20,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle titleLg({Color color = AppColors.brandNavy}) =>
      GoogleFonts.redHatText(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle titleMd({Color color = AppColors.brandNavy}) =>
      GoogleFonts.instrumentSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 20 / 15,
        color: color,
      );

  static TextStyle bodyLg({Color color = AppColors.brandNavy}) =>
      GoogleFonts.instrumentSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        color: color,
      );

  static TextStyle bodyMd({Color color = AppColors.onSurface}) =>
      GoogleFonts.instrumentSans(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 18 / 13,
        color: color,
      );

  static TextStyle bodySm({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.instrumentSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle labelLg({Color color = AppColors.brandNavy}) =>
      GoogleFonts.instrumentSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 18 / 14,
        color: color,
      );

  static TextStyle labelMd({Color color = AppColors.brandNavy}) =>
      GoogleFonts.instrumentSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        color: color,
      );

  static TextStyle labelSm({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.instrumentSans(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 14 / 11,
        letterSpacing: 0.1,
        color: color,
      );

  static TextStyle monoMd({Color color = AppColors.brandNavy}) =>
      GoogleFonts.splineSansMono(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 18 / 13,
        color: color,
      );

  static TextStyle monoSm({Color color = AppColors.onSurfaceVariant}) =>
      GoogleFonts.splineSansMono(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 16 / 11,
        color: color,
      );
}
