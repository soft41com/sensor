import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/compass_controller.dart';
import '../theme/theme.dart';
import '../widgets/animated_metric_value.dart';
import '../widgets/app_card.dart';
import '../widgets/info_card_grid.dart';
import '../widgets/staggered_entrance.dart';
import '../widgets/status_badge.dart';

class CompassScreen extends StatelessWidget {
  const CompassScreen({
    super.key,
    required this.controller,
  });

  final CompassController controller;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: SingleChildScrollView(
          padding: AppSpacing.screenInsets,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Primary metric + status header card
              StaggeredEntrance(
                index: 0,
                child: AppCard(
                  child: ValueListenableBuilder<CompassReading>(
                    valueListenable: controller.reading,
                    builder: (context, reading, _) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.s2,
                            runSpacing: AppSpacing.s2,
                            children: <Widget>[
                              Text(
                                'Manyetik yön',
                                style: AppText.secondaryMedium(
                                  colors.textSecondary,
                                ),
                              ),
                              StatusBadge(
                                icon: reading.isMagneticNormal
                                    ? Icons.verified_rounded
                                    : Icons.warning_amber_rounded,
                                label: reading.accuracyLabel,
                                tone: reading.isMagneticNormal
                                    ? BadgeTone.positive
                                    : BadgeTone.warning,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s2),
                          Center(
                            child: AnimatedMetricValue(
                              value: reading.heading,
                              unit: '°',
                              decimals: 0,
                              duration: AppMotion.fast,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s1),
                          Center(
                            child: Text(
                              '${reading.directionName} · ${reading.directionShort}',
                              style: AppText.bodyMedium(colors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Center(
                            child: _CompassDialWidget(reading: reading),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.cardGap),
              // 2-column sensor info cards
              StaggeredEntrance(
                index: 1,
                child: ValueListenableBuilder<CompassReading>(
                  valueListenable: controller.reading,
                  builder: (context, reading, _) {
                    return InfoCardGrid(
                      items: <InfoMetricItem>[
                        InfoMetricItem(
                          icon: Icons.sensors_rounded,
                          label: 'Manyetik alan',
                          value: reading.magneticMicroTesla.toStringAsFixed(1),
                          unit: 'µT',
                          iconColor: colors.accent,
                          subtitle: reading.isSimulated
                              ? 'Örnek sensör verisi'
                              : 'Canlı manyetometre',
                        ),
                        InfoMetricItem(
                          icon: Icons.swap_vert_rounded,
                          label: 'Karşı yön',
                          value: '${reading.oppositeHeading}',
                          unit: '°',
                          iconColor: colors.compassNorth,
                          subtitle: _oppositeDirectionName(reading.heading),
                        ),
                        InfoMetricItem(
                          icon: Icons.explore_rounded,
                          label: 'Ana yön',
                          value: reading.directionShort,
                          iconColor: colors.compassNorth,
                          subtitle: reading.directionName,
                        ),
                        InfoMetricItem(
                          icon: reading.isMagneticNormal
                              ? Icons.check_circle_outline_rounded
                              : Icons.error_outline_rounded,
                          label: 'Sensör durumu',
                          value: reading.isMagneticNormal ? 'İyi' : 'Dikkat',
                          iconColor: reading.isMagneticNormal
                              ? colors.positive
                              : colors.warning,
                          subtitle: reading.accuracyLabel,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _oppositeDirectionName(double heading) {
    final opp = (heading + 180.0) % 360.0;
    const names = <String>[
      'Kuzey',
      'Kuzeydoğu',
      'Doğu',
      'Güneydoğu',
      'Güney',
      'Güneybatı',
      'Batı',
      'Kuzeybatı',
    ];
    return names[((opp + 22.5) ~/ 45) % 8];
  }
}

class _CompassDialWidget extends StatelessWidget {
  const _CompassDialWidget({required this.reading});

  final CompassReading reading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final duration = AppMotion.resolve(context, AppMotion.fast);

    return LayoutBuilder(
      builder: (context, constraints) {
        final dialSize = math.min(constraints.maxWidth, 276.0).clamp(216.0, 276.0);
        final centerSize = dialSize * 0.42;

        return RepaintBoundary(
          child: SizedBox(
            width: dialSize,
            height: dialSize + AppSpacing.s3,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: <Widget>[
                // Fixed top north indicator needle
                Positioned(
                  top: 0,
                  child: CustomPaint(
                    size: const Size(20, 14),
                    painter: _FixedTopPointerPainter(color: colors.compassNorth),
                  ),
                ),
                // Rotating compass dial (shortest path via unwrapped turns)
                SizedBox(
                  width: dialSize,
                  height: dialSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      AnimatedRotation(
                        turns: -reading.continuousHeading / 360.0,
                        duration: duration,
                        curve: AppMotion.curve,
                        child: CustomPaint(
                          size: Size.square(dialSize),
                          painter: _CompassDialPainter(
                            colors: colors,
                            degreeStyle: AppText.captionNumeric(
                              colors.textSecondary,
                            ),
                            cardinalStyle: AppText.bodyMedium(
                              colors.textPrimary,
                            ).copyWith(fontWeight: FontWeight.w700),
                            northStyle: AppText.bodyMedium(
                              colors.compassNorth,
                            ).copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      // Stationary center medallion displaying direction & degree
                      Container(
                        width: centerSize,
                        height: centerSize,
                        padding: const EdgeInsets.all(AppSpacing.s2),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.border,
                            width: AppSpacing.borderWidth,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: colors.shadowSm,
                              blurRadius: AppSpacing.s2,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                '${reading.roundedHeading}°',
                                style: AppText.title(colors.textPrimary)
                                    .copyWith(fontFeatures: AppText.tabular),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                reading.directionName,
                                style: AppText.caption(colors.textSecondary)
                                    .copyWith(fontWeight: FontWeight.w600),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FixedTopPointerPainter extends CustomPainter {
  const _FixedTopPointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(size.width * 0.12, 2)
      ..quadraticBezierTo(size.width / 2, 0, size.width * 0.88, 2)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _FixedTopPointerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _CompassDialPainter extends CustomPainter {
  const _CompassDialPainter({
    required this.colors,
    required this.degreeStyle,
    required this.cardinalStyle,
    required this.northStyle,
  });

  final AppColorTokens colors;
  final TextStyle degreeStyle;
  final TextStyle cardinalStyle;
  final TextStyle northStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    // Dial background & outer ring
    canvas.drawCircle(center, radius, Paint()..color = colors.surfaceSubtle);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = colors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final minorTickPaint = Paint()
      ..color = colors.textSecondary.withValues(alpha: 0.45)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    final majorTickPaint = Paint()
      ..color = colors.textPrimary.withValues(alpha: 0.75)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    final northTickPaint = Paint()
      ..color = colors.compassNorth
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    // 5-degree thin ticks and 30-degree thick ticks
    for (int deg = 0; deg < 360; deg += 5) {
      final rad = (deg - 90) * math.pi / 180.0;
      final isMajor = deg % 30 == 0;
      final isNorth = deg == 0;
      final tickLen = isMajor ? 12.0 : 6.0;
      final outerR = radius - 4.0;
      final innerR = outerR - tickLen;

      final p1 = Offset(
        center.dx + outerR * math.cos(rad),
        center.dy + outerR * math.sin(rad),
      );
      final p2 = Offset(
        center.dx + innerR * math.cos(rad),
        center.dy + innerR * math.sin(rad),
      );
      canvas.drawLine(
        p1,
        p2,
        isNorth ? northTickPaint : (isMajor ? majorTickPaint : minorTickPaint),
      );
    }

    // Degree numbers every 30 degrees (0, 30, 60, ..., 330)
    final degreeRingR = radius - 28.0;
    for (int deg = 0; deg < 360; deg += 30) {
      final rad = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        center.dx + degreeRingR * math.cos(rad),
        center.dy + degreeRingR * math.sin(rad),
      );
      _drawRotatedText(
        canvas,
        text: '$deg',
        style: deg == 0
            ? degreeStyle.copyWith(
                color: colors.compassNorth,
                fontWeight: FontWeight.w700,
              )
            : degreeStyle,
        position: pos,
        angleRad: deg * math.pi / 180.0,
      );
    }

    // Cardinal letters K, D, G, B (K highlighted in orange)
    const cardinals = <(int, String, bool)>[
      (0, 'K', true),
      (90, 'D', false),
      (180, 'G', false),
      (270, 'B', false),
    ];
    final cardinalRingR = radius - 48.0;
    for (final (deg, letter, isNorth) in cardinals) {
      final rad = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        center.dx + cardinalRingR * math.cos(rad),
        center.dy + cardinalRingR * math.sin(rad),
      );
      _drawRotatedText(
        canvas,
        text: letter,
        style: isNorth ? northStyle : cardinalStyle,
        position: pos,
        angleRad: deg * math.pi / 180.0,
      );
    }
  }

  void _drawRotatedText(
    Canvas canvas, {
    required String text,
    required TextStyle style,
    required Offset position,
    required double angleRad,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(angleRad);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
