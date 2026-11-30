import 'package:flutter/material.dart';

import '../theme/theme.dart';

enum BadgeTone { neutral, accent, positive, warning, danger, compassNorth }

/// Rounded-full badge that always conveys status with both icon and text.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.icon,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.numeric = false,
  });

  final IconData icon;
  final String label;
  final BadgeTone tone;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final duration = AppMotion.resolve(context, AppMotion.normal);

    final (Color bg, Color fg, Color borderColor) = switch (tone) {
      BadgeTone.neutral => (
          colors.surfaceSubtle,
          colors.textSecondary,
          colors.border,
        ),
      BadgeTone.accent => (
          colors.accentSoft,
          colors.accentOnSoft,
          colors.accent.withValues(alpha: 0.28),
        ),
      BadgeTone.positive => (
          colors.positiveSoft,
          colors.positiveOnSoft,
          colors.positive.withValues(alpha: 0.30),
        ),
      BadgeTone.warning => (
          colors.warningSoft,
          colors.warningOnSoft,
          colors.warning.withValues(alpha: 0.30),
        ),
      BadgeTone.danger => (
          colors.dangerSoft,
          colors.dangerOnSoft,
          colors.danger.withValues(alpha: 0.30),
        ),
      BadgeTone.compassNorth => (
          colors.compassNorthSoft,
          colors.compassNorthOnSoft,
          colors.compassNorth.withValues(alpha: 0.30),
        ),
    };

    final textStyle = numeric
        ? AppText.captionNumeric(fg).copyWith(fontWeight: FontWeight.w600)
        : AppText.caption(fg).copyWith(fontWeight: FontWeight.w600);

    return AnimatedContainer(
      duration: duration,
      curve: AppMotion.curve,
      padding: AppSpacing.badgeInsets,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillBorder,
        border: Border.all(
          color: borderColor,
          width: AppSpacing.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: AppSpacing.iconSm, color: fg),
          const SizedBox(width: AppSpacing.s1 + 2),
          Flexible(
            child: Text(
              label,
              style: textStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
