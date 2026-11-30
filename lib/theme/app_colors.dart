import 'package:flutter/material.dart';

/// Tailwind CSS color tokens for light and dark themes.
abstract final class AppColors {
  // Slate scale
  static const Color white = Color(0xFFFFFFFF);
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate950 = Color(0xFF020617);

  // Sky (primary accent)
  static const Color sky50 = Color(0xFFF0F9FF);
  static const Color sky300 = Color(0xFF7DD3FC);
  static const Color sky400 = Color(0xFF38BDF8);
  static const Color sky500 = Color(0xFF0EA5E9);
  static const Color sky700 = Color(0xFF0369A1);
  static const Color sky950 = Color(0xFF082F49);

  // Emerald (positive / level / safe)
  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald300 = Color(0xFF6EE7B7);
  static const Color emerald400 = Color(0xFF34D399);
  static const Color emerald500 = Color(0xFF10B981);
  static const Color emerald700 = Color(0xFF047857);
  static const Color emerald950 = Color(0xFF022C22);

  // Amber (warning)
  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber300 = Color(0xFFFCD34D);
  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber500 = Color(0xFFF59E0B);
  static const Color amber800 = Color(0xFF92400E);
  static const Color amber950 = Color(0xFF451A03);

  // Rose (danger)
  static const Color rose50 = Color(0xFFFFF1F2);
  static const Color rose300 = Color(0xFFFDA4AF);
  static const Color rose400 = Color(0xFFFB7185);
  static const Color rose500 = Color(0xFFF43F5E);
  static const Color rose700 = Color(0xFFBE123C);
  static const Color rose950 = Color(0xFF4C0519);

  // Orange (compass north needle)
  static const Color orange50 = Color(0xFFFFF7ED);
  static const Color orange300 = Color(0xFFFDBA74);
  static const Color orange400 = Color(0xFFFB923C);
  static const Color orange500 = Color(0xFFF97316);
  static const Color orange700 = Color(0xFFC2410C);
  static const Color orange950 = Color(0xFF431407);

  static const Color shadowLight = Color(0x0D0F172A);
  static const Color shadowDark = Color(0x40000000);
}

/// Semantic color extension interpolated smoothly during theme transitions.
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  const AppColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSoft,
    required this.accentOnSoft,
    required this.positive,
    required this.positiveSoft,
    required this.positiveOnSoft,
    required this.warning,
    required this.warningSoft,
    required this.warningOnSoft,
    required this.danger,
    required this.dangerSoft,
    required this.dangerOnSoft,
    required this.compassNorth,
    required this.compassNorthSoft,
    required this.compassNorthOnSoft,
    required this.shadowSm,
    required this.gaugeTrack,
  });

  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSoft;
  final Color accentOnSoft;
  final Color positive;
  final Color positiveSoft;
  final Color positiveOnSoft;
  final Color warning;
  final Color warningSoft;
  final Color warningOnSoft;
  final Color danger;
  final Color dangerSoft;
  final Color dangerOnSoft;
  final Color compassNorth;
  final Color compassNorthSoft;
  final Color compassNorthOnSoft;
  final Color shadowSm;
  final Color gaugeTrack;

  static const AppColorTokens light = AppColorTokens(
    background: AppColors.slate50,
    surface: AppColors.white,
    surfaceSubtle: AppColors.slate100,
    border: AppColors.slate200,
    textPrimary: AppColors.slate900,
    textSecondary: AppColors.slate500,
    accent: AppColors.sky500,
    accentSoft: AppColors.sky50,
    accentOnSoft: AppColors.sky700,
    positive: AppColors.emerald500,
    positiveSoft: AppColors.emerald50,
    positiveOnSoft: AppColors.emerald700,
    warning: AppColors.amber500,
    warningSoft: AppColors.amber50,
    warningOnSoft: AppColors.amber800,
    danger: AppColors.rose500,
    dangerSoft: AppColors.rose50,
    dangerOnSoft: AppColors.rose700,
    compassNorth: AppColors.orange500,
    compassNorthSoft: AppColors.orange50,
    compassNorthOnSoft: AppColors.orange700,
    shadowSm: AppColors.shadowLight,
    gaugeTrack: AppColors.slate200,
  );

  static const AppColorTokens dark = AppColorTokens(
    background: AppColors.slate950,
    surface: AppColors.slate900,
    surfaceSubtle: AppColors.slate950,
    border: AppColors.slate800,
    textPrimary: AppColors.slate50,
    textSecondary: AppColors.slate400,
    accent: AppColors.sky400,
    accentSoft: AppColors.sky950,
    accentOnSoft: AppColors.sky300,
    positive: AppColors.emerald400,
    positiveSoft: AppColors.emerald950,
    positiveOnSoft: AppColors.emerald300,
    warning: AppColors.amber400,
    warningSoft: AppColors.amber950,
    warningOnSoft: AppColors.amber300,
    danger: AppColors.rose400,
    dangerSoft: AppColors.rose950,
    dangerOnSoft: AppColors.rose300,
    compassNorth: AppColors.orange400,
    compassNorthSoft: AppColors.orange950,
    compassNorthOnSoft: AppColors.orange300,
    shadowSm: AppColors.shadowDark,
    gaugeTrack: AppColors.slate800,
  );

  static AppColorTokens of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColorTokens>();
    assert(ext != null, 'AppColorTokens must be registered in ThemeData.');
    return ext ?? light;
  }

  @override
  AppColorTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? accentSoft,
    Color? accentOnSoft,
    Color? positive,
    Color? positiveSoft,
    Color? positiveOnSoft,
    Color? warning,
    Color? warningSoft,
    Color? warningOnSoft,
    Color? danger,
    Color? dangerSoft,
    Color? dangerOnSoft,
    Color? compassNorth,
    Color? compassNorthSoft,
    Color? compassNorthOnSoft,
    Color? shadowSm,
    Color? gaugeTrack,
  }) {
    return AppColorTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentOnSoft: accentOnSoft ?? this.accentOnSoft,
      positive: positive ?? this.positive,
      positiveSoft: positiveSoft ?? this.positiveSoft,
      positiveOnSoft: positiveOnSoft ?? this.positiveOnSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      warningOnSoft: warningOnSoft ?? this.warningOnSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      dangerOnSoft: dangerOnSoft ?? this.dangerOnSoft,
      compassNorth: compassNorth ?? this.compassNorth,
      compassNorthSoft: compassNorthSoft ?? this.compassNorthSoft,
      compassNorthOnSoft: compassNorthOnSoft ?? this.compassNorthOnSoft,
      shadowSm: shadowSm ?? this.shadowSm,
      gaugeTrack: gaugeTrack ?? this.gaugeTrack,
    );
  }

  @override
  AppColorTokens lerp(covariant ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentOnSoft: Color.lerp(accentOnSoft, other.accentOnSoft, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      positiveSoft: Color.lerp(positiveSoft, other.positiveSoft, t)!,
      positiveOnSoft: Color.lerp(positiveOnSoft, other.positiveOnSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      warningOnSoft: Color.lerp(warningOnSoft, other.warningOnSoft, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      dangerOnSoft: Color.lerp(dangerOnSoft, other.dangerOnSoft, t)!,
      compassNorth: Color.lerp(compassNorth, other.compassNorth, t)!,
      compassNorthSoft: Color.lerp(compassNorthSoft, other.compassNorthSoft, t)!,
      compassNorthOnSoft: Color.lerp(
        compassNorthOnSoft,
        other.compassNorthOnSoft,
        t,
      )!,
      shadowSm: Color.lerp(shadowSm, other.shadowSm, t)!,
      gaugeTrack: Color.lerp(gaugeTrack, other.gaugeTrack, t)!,
    );
  }
}
