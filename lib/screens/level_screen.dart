import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/level_controller.dart';
import '../theme/theme.dart';
import '../widgets/animated_metric_value.dart';
import '../widgets/app_card.dart';
import '../widgets/info_card_grid.dart';
import '../widgets/staggered_entrance.dart';
import '../widgets/status_badge.dart';

class LevelScreen extends StatelessWidget {
  const LevelScreen({
    super.key,
    required this.controller,
  });

  final LevelController controller;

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
              // Main circular bubble level card
              StaggeredEntrance(
                index: 0,
                child: AppCard(
                  child: ValueListenableBuilder<LevelReading>(
                    valueListenable: controller.reading,
                    builder: (context, reading, _) {
                      final (IconData statusIcon, BadgeTone statusTone) =
                          switch (reading.status) {
                        LevelStatus.level => (
                            Icons.check_circle_rounded,
                            BadgeTone.positive,
                          ),
                        LevelStatus.slightTilt => (
                            Icons.tune_rounded,
                            BadgeTone.warning,
                          ),
                        LevelStatus.tilted => (
                            Icons.screen_rotation_alt_rounded,
                            BadgeTone.danger,
                          ),
                      };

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
                                'Yüzey eğimi',
                                style: AppText.secondaryMedium(
                                  colors.textSecondary,
                                ),
                              ),
                              StatusBadge(
                                icon: statusIcon,
                                label: reading.statusLabel,
                                tone: statusTone,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s2),
                          Center(
                            child: AnimatedMetricValue(
                              value: reading.totalTilt,
                              unit: '°',
                              decimals: 1,
                              duration: AppMotion.fast,
                              valueColor: reading.isLevel
                                  ? colors.positive
                                  : colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Center(
                            child: _BubbleLevelGauge(reading: reading),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          // Calibration action buttons (>= 48 dp touch target)
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: AppSpacing.s2,
                            runSpacing: AppSpacing.s2,
                            children: <Widget>[
                              OutlinedButton.icon(
                                onPressed: controller.calibrateZero,
                                icon: const Icon(
                                  Icons.my_location_rounded,
                                  size: AppSpacing.iconMd,
                                ),
                                label: const Text('Sıfırla'),
                              ),
                              if (reading.isCalibrated)
                                OutlinedButton.icon(
                                  onPressed: controller.resetCalibration,
                                  icon: const Icon(
                                    Icons.restart_alt_rounded,
                                    size: AppSpacing.iconMd,
                                  ),
                                  label: const Text('Kalibrasyonu kaldır'),
                                ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.cardGap),
              // 2-column tilt metrics grid
              StaggeredEntrance(
                index: 1,
                child: ValueListenableBuilder<LevelReading>(
                  valueListenable: controller.reading,
                  builder: (context, reading, _) {
                    return InfoCardGrid(
                      items: <InfoMetricItem>[
                        InfoMetricItem(
                          icon: Icons.swap_horiz_rounded,
                          label: 'Sağ-sol açı',
                          value: _signed(reading.roll),
                          unit: '°',
                          iconColor: colors.accent,
                          subtitle: reading.roll.abs() <= 1.0
                              ? 'Dengede'
                              : (reading.roll > 0 ? 'Sağa eğik' : 'Sola eğik'),
                        ),
                        InfoMetricItem(
                          icon: Icons.swap_vert_rounded,
                          label: 'Ön-arka açı',
                          value: _signed(reading.pitch),
                          unit: '°',
                          iconColor: colors.compassNorth,
                          subtitle: reading.pitch.abs() <= 1.0
                              ? 'Dengede'
                              : (reading.pitch > 0 ? 'Öne eğik' : 'Arkaya eğik'),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.cardGap),
              // Last 10 seconds dual-line mini chart (fl_chart)
              StaggeredEntrance(
                index: 2,
                child: AppCard(
                  child: ValueListenableBuilder<LevelReading>(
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
                                'Son 10 saniye eğim geçmişi',
                                style: AppText.secondaryMedium(
                                  colors.textPrimary,
                                ),
                              ),
                              Wrap(
                                spacing: AppSpacing.s2,
                                runSpacing: AppSpacing.s1,
                                children: <Widget>[
                                  _ChartLegendDot(
                                    color: colors.accent,
                                    label: 'Sağ-sol',
                                  ),
                                  _ChartLegendDot(
                                    color: colors.compassNorth,
                                    label: 'Ön-arka',
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s3),
                          RepaintBoundary(
                            child: SizedBox(
                              height: AppSpacing.miniChartHeight,
                              child: _LevelHistoryChart(
                                history: reading.history,
                                colors: colors,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _signed(double value) {
    final clean = value.abs() < 0.05 ? 0.0 : value;
    final prefix = clean > 0 ? '+' : '';
    return '$prefix${clean.toStringAsFixed(1)}';
  }
}

class _BubbleLevelGauge extends StatefulWidget {
  const _BubbleLevelGauge({required this.reading});

  final LevelReading reading;

  @override
  State<_BubbleLevelGauge> createState() => _BubbleLevelGaugeState();
}

class _BubbleLevelGaugeState extends State<_BubbleLevelGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _wasLevel = false;

  @override
  void initState() {
    super.initState();
    _wasLevel = widget.reading.isLevel;
    _pulseController = AnimationController(
      vsync: this,
      duration: AppMotion.slow,
    );
  }

  @override
  void didUpdateWidget(covariant _BubbleLevelGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isNowLevel = widget.reading.isLevel;
    if (isNowLevel && !_wasLevel) {
      final duration = AppMotion.resolve(context, AppMotion.slow);
      if (duration != Duration.zero) {
        _pulseController
          ..duration = duration
          ..forward(from: 0.0);
      }
    }
    _wasLevel = isNowLevel;
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final duration = AppMotion.resolve(context, AppMotion.fast);
    final isLevel = widget.reading.isLevel;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, 248.0).clamp(196.0, 248.0);
        final bubbleSize = size * 0.165;
        final maxTravel = (size / 2) - (bubbleSize / 2) - 8.0;

        // 15° maps to the outer edge; 5° and 10° are concentric rings.
        const maxRangeDeg = 15.0;
        var dx = (widget.reading.roll / maxRangeDeg) * maxTravel;
        var dy = (widget.reading.pitch / maxRangeDeg) * maxTravel;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist > maxTravel && dist > 0) {
          dx = dx / dist * maxTravel;
          dy = dy / dist * maxTravel;
        }

        final bubbleLeft = (size / 2) - (bubbleSize / 2) + dx;
        final bubbleTop = (size / 2) - (bubbleSize / 2) + dy;

        return RepaintBoundary(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              children: <Widget>[
                // Static concentric rings (center, 5°, 10°), crosshairs & one-shot pulse
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      size: Size.square(size),
                      painter: _BubbleLevelPainter(
                        colors: colors,
                        isLevel: isLevel,
                        pulseProgress: _pulseController.value,
                        labelStyle: AppText.captionNumeric(
                          colors.textSecondary,
                        ),
                      ),
                    );
                  },
                ),
                // Smoothly gliding bubble using AnimatedPositioned
                AnimatedPositioned(
                  duration: duration,
                  curve: AppMotion.curve,
                  left: bubbleLeft,
                  top: bubbleTop,
                  child: AnimatedContainer(
                    duration: AppMotion.resolve(context, AppMotion.normal),
                    curve: AppMotion.curve,
                    width: bubbleSize,
                    height: bubbleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isLevel
                          ? colors.positive
                          : colors.accent,
                      border: Border.all(
                        color: AppColors.white.withValues(alpha: 0.75),
                        width: 2.0,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: (isLevel ? colors.positive : colors.accent)
                              .withValues(alpha: 0.35),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Align(
                      alignment: const Alignment(-0.35, -0.35),
                      child: Container(
                        width: bubbleSize * 0.28,
                        height: bubbleSize * 0.28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.white.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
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

class _BubbleLevelPainter extends CustomPainter {
  const _BubbleLevelPainter({
    required this.colors,
    required this.isLevel,
    required this.pulseProgress,
    required this.labelStyle,
  });

  final AppColorTokens colors;
  final bool isLevel;
  final double pulseProgress;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2 - 2;
    final ring5R = outerR * (5.0 / 15.0);
    final ring10R = outerR * (10.0 / 15.0);
    final centerRingR = size.width * 0.11;

    // Circular basin fill
    canvas.drawCircle(center, outerR, Paint()..color = colors.surfaceSubtle);

    // Subtle emerald glow when level
    if (isLevel) {
      canvas.drawCircle(
        center,
        centerRingR + 4,
        Paint()..color = colors.positive.withValues(alpha: 0.14),
      );
    }

    // One-shot gentle emerald pulse animation when reaching level
    if (pulseProgress > 0.0 && pulseProgress < 1.0) {
      final eased = Curves.easeOutCubic.transform(pulseProgress);
      final pulseR = centerRingR + (ring10R - centerRingR) * eased;
      final alpha = (1.0 - eased) * 0.65;
      canvas.drawCircle(
        center,
        pulseR,
        Paint()
          ..color = colors.positive.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * (1.0 - eased * 0.5),
      );
    }

    // Crosshairs
    final crossPaint = Paint()
      ..color = colors.border
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(center.dx - outerR + 8, center.dy),
      Offset(center.dx + outerR - 8, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - outerR + 8),
      Offset(center.dx, center.dy + outerR - 8),
      crossPaint,
    );

    // Concentric rings: 5°, 10°, and outer border
    final ringPaint = Paint()
      ..color = colors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, ring5R, ringPaint);
    canvas.drawCircle(center, ring10R, ringPaint);
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = isLevel ? colors.positive : colors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLevel ? 2.0 : 1.5,
    );

    // Center target ring (turns emerald when level)
    canvas.drawCircle(
      center,
      centerRingR,
      Paint()
        ..color = isLevel ? colors.positive : colors.textSecondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Degree markers (5° and 10°) placed cleanly along the top-right axis
    _drawRingLabel(canvas, '5°', Offset(center.dx + 4, center.dy - ring5R - 14));
    _drawRingLabel(
      canvas,
      '10°',
      Offset(center.dx + 4, center.dy - ring10R - 14),
    );
  }

  void _drawRingLabel(Canvas canvas, String text, Offset offset) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: labelStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _BubbleLevelPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.isLevel != isLevel ||
        oldDelegate.pulseProgress != pulseProgress;
  }
}

class _LevelHistoryChart extends StatelessWidget {
  const _LevelHistoryChart({
    required this.history,
    required this.colors,
  });

  final List<LevelSample> history;
  final AppColorTokens colors;

  @override
  Widget build(BuildContext context) {
    if (history.length < 2) {
      return const SizedBox.shrink();
    }

    final latestMs = history.last.timestampMs;
    final rollSpots = <FlSpot>[];
    final pitchSpots = <FlSpot>[];
    double maxAbs = 5.0;

    for (final s in history) {
      final sec = (s.timestampMs - latestMs) / 1000.0;
      if (sec < -10.5) continue;
      rollSpots.add(FlSpot(sec, s.roll));
      pitchSpots.add(FlSpot(sec, s.pitch));
      maxAbs = math.max(maxAbs, math.max(s.roll.abs(), s.pitch.abs()));
    }
    final yBound = (maxAbs * 1.15).clamp(5.0, 50.0).ceilToDouble();

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s3),
      child: LineChart(
      LineChartData(
        minX: -10,
        maxX: 0,
        minY: -yBound,
        maxY: yBound,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yBound / 2,
          getDrawingHorizontalLine: (value) => FlLine(
            color: value == 0
                ? colors.textSecondary.withValues(alpha: 0.35)
                : colors.border,
            strokeWidth: value == 0 ? 1.2 : 0.8,
            dashArray: value == 0 ? null : <int>[4, 4],
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              interval: yBound,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.round()}°',
                  style: AppText.captionNumeric(colors.textSecondary),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 5,
              getTitlesWidget: (value, meta) {
                final text = value == 0 ? 'Şimdi' : '${value.round()} sn';
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s1),
                  child: Text(
                    text,
                    style: AppText.captionNumeric(colors.textSecondary),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: <LineChartBarData>[
          LineChartBarData(
            spots: rollSpots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: colors.accent,
            barWidth: 2.2,
            dotData: const FlDotData(show: false),
          ),
          LineChartBarData(
            spots: pitchSpots,
            isCurved: true,
            curveSmoothness: 0.25,
            color: colors.compassNorth,
            barWidth: 2.2,
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
      duration: Duration.zero,
    ),
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.s1 + 2),
        Text(
          label,
          style: AppText.caption(colors.textSecondary),
        ),
      ],
    );
  }
}
