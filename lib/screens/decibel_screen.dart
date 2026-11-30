import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/decibel_controller.dart';
import '../theme/theme.dart';
import '../widgets/animated_metric_value.dart';
import '../widgets/app_card.dart';
import '../widgets/info_card_grid.dart';
import '../widgets/staggered_entrance.dart';
import '../widgets/status_badge.dart';

class DecibelScreen extends StatelessWidget {
  const DecibelScreen({
    super.key,
    required this.controller,
  });

  final DecibelController controller;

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
              // Semicircular arc gauge + live readout + level bar
              StaggeredEntrance(
                index: 0,
                child: AppCard(
                  child: ValueListenableBuilder<DecibelReading>(
                    valueListenable: controller.reading,
                    builder: (context, reading, _) {
                      final (Color zoneColor, BadgeTone zoneTone, IconData zoneIcon) =
                          _zoneVisuals(reading.zone, colors);
                      final animDuration = AppMotion.resolve(
                        context,
                        AppMotion.normal,
                      );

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
                                'Ses seviyesi',
                                style: AppText.secondaryMedium(
                                  colors.textSecondary,
                                ),
                              ),
                              StatusBadge(
                                icon: zoneIcon,
                                label: reading.levelLabel,
                                tone: zoneTone,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s3),
                          // Semicircular 0-120 dB gauge with zone arcs & needle
                          Center(
                            child: _DecibelArcGauge(
                              decibel: reading.needleDb,
                              zoneColor: zoneColor,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s1),
                          Center(
                            child: AnimatedMetricValue(
                              value: reading.displayDb,
                              unit: 'dB',
                              decimals: 1,
                              duration: AppMotion.numericFast,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s3),
                          // Smoothly transitioning level bar using AnimatedContainer
                          _AnimatedLevelBar(
                            valueFraction:
                                (reading.needleDb / 120.0).clamp(0.0, 1.0),
                            color: zoneColor,
                            duration: animDuration,
                          ),
                          const SizedBox(height: AppSpacing.s3),
                          // Min / Avg / Max rounded-full chips
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: AppSpacing.s2,
                            runSpacing: AppSpacing.s2,
                            children: <Widget>[
                              StatusBadge(
                                icon: Icons.arrow_downward_rounded,
                                label:
                                    'En düşük ${reading.minDb.toStringAsFixed(0)} dB',
                                tone: BadgeTone.positive,
                                numeric: true,
                              ),
                              StatusBadge(
                                icon: Icons.equalizer_rounded,
                                label:
                                    'Ortalama ${reading.avgDb.toStringAsFixed(0)} dB',
                                tone: BadgeTone.accent,
                                numeric: true,
                              ),
                              StatusBadge(
                                icon: Icons.arrow_upward_rounded,
                                label:
                                    'En yüksek ${reading.maxDb.toStringAsFixed(0)} dB',
                                tone: reading.maxDb >= 80
                                    ? BadgeTone.danger
                                    : (reading.maxDb >= 60
                                        ? BadgeTone.warning
                                        : BadgeTone.neutral),
                                numeric: true,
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
              // Last 30 seconds live line chart (fl_chart)
              StaggeredEntrance(
                index: 1,
                child: AppCard(
                  child: ValueListenableBuilder<DecibelReading>(
                    valueListenable: controller.reading,
                    builder: (context, reading, _) {
                      final (Color zoneColor, _, _) =
                          _zoneVisuals(reading.zone, colors);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacing.s2,
                            runSpacing: AppSpacing.s1,
                            children: <Widget>[
                              Text(
                                'Son 30 saniye ses grafiği',
                                style: AppText.secondaryMedium(
                                  colors.textPrimary,
                                ),
                              ),
                              Text(
                                '0 – 120 dB',
                                style: AppText.captionNumeric(
                                  colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s3),
                          RepaintBoundary(
                            child: SizedBox(
                              height: AppSpacing.chartHeight,
                              child: _DecibelLiveChart(
                                history: reading.history,
                                lineColor: zoneColor,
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
              const SizedBox(height: AppSpacing.cardGap),
              // 2-column reference & session cards + action buttons
              StaggeredEntrance(
                index: 2,
                child: ValueListenableBuilder<DecibelReading>(
                  valueListenable: controller.reading,
                  builder: (context, reading, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        InfoCardGrid(
                          items: <InfoMetricItem>[
                            InfoMetricItem(
                              icon: Icons.hearing_rounded,
                              label: 'Referans karşılaştırma',
                              value: _referenceComparison(reading.displayDb),
                              iconColor: colors.accent,
                              subtitle: 'Yaklaşık ortam eşdeğeri',
                            ),
                            InfoMetricItem(
                              icon: reading.isSimulated
                                  ? Icons.mic_none_rounded
                                  : Icons.mic_rounded,
                              label: 'Ölçüm kaynağı',
                              value: reading.isSimulated ? 'Örnek' : 'Mikrofon',
                              iconColor: reading.isSimulated
                                  ? colors.warning
                                  : colors.positive,
                              subtitle: reading.isSimulated
                                  ? 'Simülasyon verisi'
                                  : 'Canlı ses girişi',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.cardGap),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: AppSpacing.s2,
                          runSpacing: AppSpacing.s2,
                          children: <Widget>[
                            OutlinedButton.icon(
                              onPressed: controller.resetStats,
                              icon: const Icon(
                                Icons.refresh_rounded,
                                size: AppSpacing.iconMd,
                              ),
                              label: const Text('En düşük / en yüksek sıfırla'),
                            ),
                            if (reading.isSimulated &&
                                !kIsWeb &&
                                defaultTargetPlatform == TargetPlatform.android)
                              FilledButton.icon(
                                onPressed: controller.requestLiveMicrophone,
                                icon: const Icon(
                                  Icons.mic_rounded,
                                  size: AppSpacing.iconMd,
                                ),
                                label: const Text('Mikrofonu aç'),
                              ),
                          ],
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

  static (Color, BadgeTone, IconData) _zoneVisuals(
    DecibelZone zone,
    AppColorTokens colors,
  ) {
    return switch (zone) {
      DecibelZone.safe => (
          colors.positive,
          BadgeTone.positive,
          Icons.volume_down_rounded,
        ),
      DecibelZone.moderate => (
          colors.warning,
          BadgeTone.warning,
          Icons.volume_up_rounded,
        ),
      DecibelZone.loud => (
          colors.danger,
          BadgeTone.danger,
          Icons.warning_rounded,
        ),
    };
  }

  static String _referenceComparison(double db) {
    if (db < 35) return 'Kütüphane';
    if (db < 55) return 'Sakin oda';
    if (db < 70) return 'Sohbet';
    if (db < 85) return 'Trafik';
    return 'Yüksek ses';
  }
}

class _DecibelArcGauge extends StatelessWidget {
  const _DecibelArcGauge({
    required this.decibel,
    required this.zoneColor,
  });

  final double decibel;
  final Color zoneColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final duration = AppMotion.resolve(context, AppMotion.numericFast);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(constraints.maxWidth, 296.0).clamp(220.0, 296.0);
        final height = width * 0.58;

        return RepaintBoundary(
          child: AnimatedContainer(
            duration: AppMotion.resolve(context, AppMotion.normal),
            curve: AppMotion.curve,
            padding: const EdgeInsets.only(top: AppSpacing.s1),
            decoration: BoxDecoration(
              borderRadius: AppRadius.cardBorder,
              gradient: RadialGradient(
                center: const Alignment(0, 0.85),
                radius: 0.9,
                colors: <Color>[
                  zoneColor.withValues(alpha: 0.08),
                  colors.surface.withValues(alpha: 0.0),
                ],
              ),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: decibel.clamp(0.0, 120.0)),
              duration: duration,
              curve: AppMotion.curve,
              builder: (context, animatedDb, _) {
                return CustomPaint(
                  size: Size(width, height),
                  painter: _DecibelArcPainter(
                    decibel: animatedDb,
                    colors: colors,
                    activeZoneColor: zoneColor,
                    labelStyle: AppText.captionNumeric(colors.textSecondary),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _DecibelArcPainter extends CustomPainter {
  const _DecibelArcPainter({
    required this.decibel,
    required this.colors,
    required this.activeZoneColor,
    required this.labelStyle,
  });

  final double decibel;
  final AppColorTokens colors;
  final Color activeZoneColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 16);
    final radius = math.min(size.width / 2 - 22, size.height - 28);
    final arcRect = Rect.fromCircle(center: center, radius: radius);
    const strokeWidth = 14.0;

    // Background neutral track
    canvas.drawArc(
      arcRect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = colors.gaugeTrack
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // Three color zones: 0-60 emerald (50%), 60-80 amber (16.7%), 80-120 rose (33.3%)
    const gap = 0.03;
    final zones = <(double, double, Color)>[
      (0.0, 60.0 / 120.0 - gap, colors.positive),
      (60.0 / 120.0 + gap / 2, 80.0 / 120.0 - gap, colors.warning),
      (80.0 / 120.0 + gap / 2, 1.0, colors.danger),
    ];

    for (final (startFrac, endFrac, color) in zones) {
      final startAngle = math.pi + startFrac * math.pi;
      final sweep = (endFrac - startFrac) * math.pi;
      canvas.drawArc(
        arcRect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    // Scale labels at 0, 60, 80, 120 dB (strictly >= 12 sp)
    for (final mark in const <int>[0, 60, 80, 120]) {
      final frac = mark / 120.0;
      final angle = math.pi + frac * math.pi;
      final labelR = radius - 26;
      final pos = Offset(
        center.dx + labelR * math.cos(angle),
        center.dy + labelR * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(text: '$mark', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }

    // Rotating needle
    final needleFrac = (decibel / 120.0).clamp(0.0, 1.0);
    final needleAngle = math.pi + needleFrac * math.pi;
    final needleLen = radius - 10;
    final tip = Offset(
      center.dx + needleLen * math.cos(needleAngle),
      center.dy + needleLen * math.sin(needleAngle),
    );

    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = colors.textPrimary
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    // Center hub colored with the active zone
    canvas.drawCircle(center, 8.5, Paint()..color = activeZoneColor);
    canvas.drawCircle(center, 3.8, Paint()..color = colors.surface);
  }

  @override
  bool shouldRepaint(covariant _DecibelArcPainter oldDelegate) {
    return oldDelegate.decibel != decibel ||
        oldDelegate.colors != colors ||
        oldDelegate.activeZoneColor != activeZoneColor;
  }
}

class _AnimatedLevelBar extends StatelessWidget {
  const _AnimatedLevelBar({
    required this.valueFraction,
    required this.color,
    required this.duration,
  });

  final double valueFraction;
  final Color color;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final fillWidth = constraints.maxWidth * valueFraction;
        return Container(
          height: AppSpacing.s2 + 2,
          decoration: BoxDecoration(
            color: colors.gaugeTrack,
            borderRadius: AppRadius.pillBorder,
          ),
          alignment: Alignment.centerLeft,
          child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.curve,
            width: math.max(AppSpacing.s2, fillWidth),
            height: AppSpacing.s2 + 2,
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.pillBorder,
            ),
          ),
        );
      },
    );
  }
}

class _DecibelLiveChart extends StatelessWidget {
  const _DecibelLiveChart({
    required this.history,
    required this.lineColor,
    required this.colors,
  });

  final List<DecibelSample> history;
  final Color lineColor;
  final AppColorTokens colors;

  @override
  Widget build(BuildContext context) {
    if (history.length < 2) {
      return const SizedBox.shrink();
    }

    final latestMs = history.last.timestampMs;
    final spots = <FlSpot>[];
    for (final s in history) {
      final sec = (s.timestampMs - latestMs) / 1000.0;
      if (sec < -31.0) continue;
      spots.add(FlSpot(sec, s.decibel));
    }

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s3),
      child: LineChart(
      LineChartData(
        minX: -30,
        maxX: 0,
        minY: 0,
        maxY: 120,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 40,
          getDrawingHorizontalLine: (value) => FlLine(
            color: value == 80
                ? colors.danger.withValues(alpha: 0.35)
                : colors.border,
            strokeWidth: 0.9,
            dashArray: <int>[4, 4],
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
              interval: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.round()}',
                  style: AppText.captionNumeric(colors.textSecondary),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 15,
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
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.2,
            color: lineColor,
            barWidth: 2.3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  lineColor.withValues(alpha: 0.22),
                  lineColor.withValues(alpha: 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
      duration: Duration.zero,
    ),
    );
  }
}
