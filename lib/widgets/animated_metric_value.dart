import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// Smoothly counts measurement digits using [TweenAnimationBuilder] with
/// tabular figures and an adjacent muted unit label.
class AnimatedMetricValue extends StatelessWidget {
  const AnimatedMetricValue({
    super.key,
    required this.value,
    required this.unit,
    this.decimals = 0,
    this.duration = AppMotion.fast,
    this.alignment = Alignment.center,
    this.showSign = false,
    this.valueColor,
  });

  final double value;
  final String unit;
  final int decimals;
  final Duration duration;
  final Alignment alignment;
  final bool showSign;
  final Color? valueColor;

  String _format(double v) {
    final normalized = v.abs() < 0.05 && decimals <= 1 ? 0.0 : v;
    final prefix = showSign && normalized > 0 ? '+' : '';
    return '$prefix${normalized.toStringAsFixed(decimals)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final resolvedDuration = AppMotion.resolve(context, duration);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: resolvedDuration,
      curve: AppMotion.curve,
      builder: (context, animatedValue, _) {
        final isDegree = unit == '°';
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: isDegree
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.baseline,
            textBaseline: isDegree ? null : TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                _format(animatedValue),
                style: AppText.metric(valueColor ?? colors.textPrimary),
              ),
              if (unit.isNotEmpty) ...<Widget>[
                SizedBox(width: isDegree ? 2 : AppSpacing.s1),
                Padding(
                  padding: EdgeInsets.only(top: isDegree ? AppSpacing.s2 : 0),
                  child: Text(
                    unit,
                    style: isDegree
                        ? AppText.unit(colors.textSecondary)
                            .copyWith(fontSize: 32, height: 1.0)
                        : AppText.unit(colors.textSecondary),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
