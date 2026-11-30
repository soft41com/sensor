import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_text.dart';

/// Animation timing tokens with reduced-motion support.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration themeTransition = Duration(milliseconds: 300);
  static const Duration numericFast = Duration(milliseconds: 160);
  static const Duration staggerStep = Duration(milliseconds: 55);

  static const Curve curve = Curves.easeOutCubic;

  /// Returns [Duration.zero] when system animations are disabled.
  static Duration resolve(BuildContext context, Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Duration.zero;
    }
    return duration;
  }
}

/// Builds Material 3 [ThemeData] exclusively from design tokens.
abstract final class AppTheme {
  static ThemeData light() => _build(
        brightness: Brightness.light,
        tokens: AppColorTokens.light,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        tokens: AppColorTokens.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required AppColorTokens tokens,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: AppColors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.accentOnSoft,
      secondary: tokens.positive,
      onSecondary: AppColors.white,
      secondaryContainer: tokens.positiveSoft,
      onSecondaryContainer: tokens.positiveOnSoft,
      tertiary: tokens.compassNorth,
      onTertiary: AppColors.white,
      tertiaryContainer: tokens.compassNorthSoft,
      onTertiaryContainer: tokens.compassNorthOnSoft,
      error: tokens.danger,
      onError: AppColors.white,
      errorContainer: tokens.dangerSoft,
      onErrorContainer: tokens.dangerOnSoft,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      onSurfaceVariant: tokens.textSecondary,
      outline: tokens.border,
      outlineVariant: tokens.border,
      shadow: tokens.shadowSm,
      scrim: AppColors.slate950,
      inverseSurface: tokens.textPrimary,
      onInverseSurface: tokens.surface,
      inversePrimary: tokens.accent,
    );

    final textTheme = AppText.buildTextTheme(
      tokens.textPrimary,
      tokens.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      textTheme: textTheme,
      dividerColor: tokens.border,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: AppText.title(tokens.textPrimary),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonBorder),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          padding: AppSpacing.buttonInsets,
          foregroundColor: tokens.textPrimary,
          side: BorderSide(color: tokens.border, width: AppSpacing.borderWidth),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonBorder),
          textStyle: AppText.secondaryMedium(tokens.textPrimary),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            AppSpacing.minTouchTarget,
            AppSpacing.minTouchTarget,
          ),
          padding: AppSpacing.buttonInsets,
          backgroundColor: tokens.accent,
          foregroundColor: AppColors.white,
          shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonBorder),
          textStyle: AppText.secondaryMedium(AppColors.white),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSpacing.navBarHeight,
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppText.caption(
            selected ? tokens.accentOnSoft : tokens.textSecondary,
          ).copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: AppSpacing.iconLg,
            color: selected ? tokens.accent : tokens.textSecondary,
          );
        }),
      ),
    );
  }
}
