import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Tailwind-style card: rounded-2xl (16 dp), 1 dp border, shadow-sm.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardInsets,
    this.borderColor,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.surface,
        borderRadius: AppRadius.cardBorder,
        border: Border.all(
          color: borderColor ?? colors.border,
          width: AppSpacing.borderWidth,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: colors.shadowSm,
            blurRadius: AppSpacing.s1,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}
