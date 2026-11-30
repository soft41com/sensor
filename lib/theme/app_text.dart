import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography tokens using Inter (with graceful system font fallback).
/// Minimum font size across the entire app is strictly 12 sp.
abstract final class AppText {
  static const double minFontSize = 12.0;
  static const List<FontFeature> tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle _inter({
    required double fontSize,
    required FontWeight fontWeight,
    double? height,
    double? letterSpacing,
    List<FontFeature>? fontFeatures,
    Color? color,
  }) {
    final safeSize = fontSize < minFontSize ? minFontSize : fontSize;
    final base = TextStyle(
      fontSize: safeSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: fontFeatures,
      color: color,
    );
    try {
      return GoogleFonts.inter(textStyle: base);
    } catch (_) {
      return base;
    }
  }

  /// Primary large metric readout: Tailwind text-7xl (72 sp), w300, tabular figures.
  static TextStyle metric(Color color) => _inter(
        fontSize: 72.0,
        fontWeight: FontWeight.w300,
        height: 1.05,
        letterSpacing: -1.5,
        fontFeatures: tabular,
        color: color,
      );

  /// Unit label paired alongside metric values.
  static TextStyle unit(Color color) => _inter(
        fontSize: 20.0,
        fontWeight: FontWeight.w400,
        height: 1.2,
        fontFeatures: tabular,
        color: color,
      );

  /// Section & screen heading: Tailwind text-xl (20 sp), semibold.
  static TextStyle title(Color color) => _inter(
        fontSize: 20.0,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.2,
        color: color,
      );

  /// Info card numeric value: Tailwind text-xl (20 sp), semibold, tabular.
  static TextStyle cardValue(Color color) => _inter(
        fontSize: 20.0,
        fontWeight: FontWeight.w600,
        height: 1.25,
        fontFeatures: tabular,
        color: color,
      );

  /// Body text: Tailwind text-base (16 sp).
  static TextStyle body(Color color) => _inter(
        fontSize: 16.0,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: color,
      );

  /// Emphasized body text: Tailwind text-base (16 sp), medium.
  static TextStyle bodyMedium(Color color) => _inter(
        fontSize: 16.0,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: color,
      );

  /// Secondary label: Tailwind text-sm (14 sp).
  static TextStyle secondary(Color color) => _inter(
        fontSize: 14.0,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: color,
      );

  /// Secondary medium label: Tailwind text-sm (14 sp), medium.
  static TextStyle secondaryMedium(Color color) => _inter(
        fontSize: 14.0,
        fontWeight: FontWeight.w500,
        height: 1.35,
        color: color,
      );

  /// Secondary tabular numeric text: 14 sp.
  static TextStyle secondaryNumeric(Color color) => _inter(
        fontSize: 14.0,
        fontWeight: FontWeight.w500,
        height: 1.35,
        fontFeatures: tabular,
        color: color,
      );

  /// Minimum allowed caption/chart tick text: Tailwind text-xs (12 sp).
  static TextStyle caption(Color color) => _inter(
        fontSize: 12.0,
        fontWeight: FontWeight.w400,
        height: 1.3,
        color: color,
      );

  /// Minimum allowed numeric caption (dial numbers, chart axes): 12 sp, tabular.
  static TextStyle captionNumeric(Color color) => _inter(
        fontSize: 12.0,
        fontWeight: FontWeight.w500,
        height: 1.25,
        fontFeatures: tabular,
        color: color,
      );

  static TextTheme buildTextTheme(Color primary, Color secondaryColor) {
    return TextTheme(
      displayLarge: metric(primary),
      titleLarge: title(primary),
      titleMedium: bodyMedium(primary),
      titleSmall: secondaryMedium(primary),
      bodyLarge: body(primary),
      bodyMedium: secondary(secondaryColor),
      bodySmall: caption(secondaryColor),
      labelLarge: secondaryMedium(primary),
      labelMedium: caption(primary),
      labelSmall: caption(secondaryColor),
    );
  }
}
