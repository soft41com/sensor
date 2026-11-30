import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/altimeter_controller.dart';
import '../theme/theme.dart';
import '../widgets/animated_metric_value.dart';
import '../widgets/app_card.dart';
import '../widgets/info_card_grid.dart';
import '../widgets/staggered_entrance.dart';
import '../widgets/status_badge.dart';

class AltimeterScreen extends StatelessWidget {
  const AltimeterScreen({
    super.key,
    required this.controller,
  });

  final AltimeterController controller;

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
              // Primary altitude value + 1-minute change badge
              StaggeredEntrance(
                index: 0,
                child: AppCard(
                  child: ValueListenableBuilder<AltimeterReading>(
                    valueListenable: controller.reading,
                    builder: (context, reading, _) {
                      final delta = reading.deltaLastMinuteM.round();
                      final (IconData deltaIcon, BadgeTone deltaTone) =
                          delta > 0
                              ? (Icons.trending_up_rounded, BadgeTone.positive)
                              : delta < 0
                                  ? (
                                      Icons.trending_down_rounded,
                                      BadgeTone.warning,
                                    )
                                  : (
                                      Icons.trending_flat_rounded,
                                      BadgeTone.accent,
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
                                'Barometrik rakım',
                                style: AppText.secondaryMedium(
                                  colors.textSecondary,
                                ),
                              ),
                              StatusBadge(
                                icon: deltaIcon,
                                label: reading.deltaBadgeText,
                                tone: deltaTone,
                                numeric: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s3),
                          Center(
                            child: AnimatedMetricValue(
                              value: reading.altitudeM,
                              unit: 'm',
                              decimals: 0,
                              duration: AppMotion.normal,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s2),
                          Center(
                            child: Text(
                              'Deniz seviyesi referansı ${reading.seaLevelPressureHpa.toStringAsFixed(1)} hPa',
                              style: AppText.secondaryNumeric(
                                colors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.cardGap),
              // 5-minute altitude & pressure charts (side-by-side on wide, stacked on compact)
              StaggeredEntrance(
                index: 1,
                child: ValueListenableBuilder<AltimeterReading>(
                  valueListenable: controller.reading,
                  builder: (context, reading, _) {
                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 520;
                        final altitudeCard = _TimeSeriesChartCard(
                          title: 'Son 5 dakika rakım',
                          valueBadge: '${reading.altitudeM.round()} m',
                          lineColor: colors.accent,
                          fillArea: true,
                          unit: 'm',
                          decimals: 0,
                          points: reading.history
                              .map((s) => (s.timestampMs, s.altitudeM))
                              .toList(),
                        );
                        final pressureCard = _TimeSeriesChartCard(
                          title: 'Basınç eğilimi',
                          valueBadge:
                              '${reading.pressureHpa.toStringAsFixed(1)} hPa',
                          lineColor: colors.positive,
                          fillArea: true,
                          unit: 'hPa',
                          decimals: 1,
                          points: reading.history
                              .map((s) => (s.timestampMs, s.pressureHpa))
                              .toList(),
                        );

                        if (isWide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(child: altitudeCard),
                              const SizedBox(width: AppSpacing.cardGap),
                              Expanded(child: pressureCard),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            altitudeCard,
                            const SizedBox(height: AppSpacing.cardGap),
                            pressureCard,
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.cardGap),
              // 2-column info cards: pressure, GPS altitude, min/max altitude
              StaggeredEntrance(
                index: 2,
                child: ValueListenableBuilder<AltimeterReading>(
                  valueListenable: controller.reading,
                  builder: (context, reading, _) {
                    return InfoCardGrid(
                      items: <InfoMetricItem>[
                        InfoMetricItem(
                          icon: Icons.speed_rounded,
                          label: 'Atmosfer basıncı',
                          value: reading.pressureHpa.toStringAsFixed(1),
                          unit: 'hPa',
                          iconColor: colors.positive,
                          subtitle: reading.isSimulated
                              ? 'Örnek barometre verisi'
                              : 'Canlı barometre',
                        ),
                        InfoMetricItem(
                          icon: Icons.gps_fixed_rounded,
                          label: 'GPS rakımı',
                          value: reading.gpsAltitudeM != null
                              ? '${reading.gpsAltitudeM!.round()}'
                              : '—',
                          unit: reading.gpsAltitudeM != null ? 'm' : null,
                          iconColor: colors.accent,
                          subtitle: reading.gpsAltitudeM != null
                              ? 'Uydu referansı'
                              : 'Konum bekleniyor',
                        ),
                        InfoMetricItem(
                          icon: Icons.arrow_upward_rounded,
                          label: 'En yüksek',
                          value: '${reading.maxAltitudeM.round()}',
                          unit: 'm',
                          iconColor: colors.compassNorth,
                          subtitle: 'Son 5 dakika',
                        ),
                        InfoMetricItem(
                          icon: Icons.arrow_downward_rounded,
                          label: 'En düşük',
                          value: '${reading.minAltitudeM.round()}',
                          unit: 'm',
                          iconColor: colors.accent,
                          subtitle: 'Son 5 dakika',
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
}

class _TimeSeriesChartCard extends StatelessWidget {
  const _TimeSeriesChartCard({
    required this.title,
    required this.valueBadge,
    required this.lineColor,
    required this.fillArea,
    required this.unit,
    required this.decimals,
    required this.points,
  });

  final String title;
  final String valueBadge;
  final Color lineColor;
  final bool fillArea;
  final String unit;
  final int decimals;
  final List<(int, double)> points;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s2,
            runSpacing: AppSpacing.s1,
            children: <Widget>[
              Text(
                title,
                style: AppText.secondaryMedium(colors.textPrimary),
              ),
              Text(
                valueBadge,
                style: AppText.captionNumeric(colors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          RepaintBoundary(
            child: SizedBox(
              height: AppSpacing.chartHeight,
              child: _FiveMinuteLineChart(
                points: points,
                lineColor: lineColor,
                fillArea: fillArea,
                decimals: decimals,
                colors: colors,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FiveMinuteLineChart extends StatelessWidget {
  const _FiveMinuteLineChart({
    required this.points,
    required this.lineColor,
    required this.fillArea,
    required this.decimals,
    required this.colors,
  });

  final List<(int, double)> points;
  final Color lineColor;
  final bool fillArea;
  final int decimals;
  final AppColorTokens colors;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const SizedBox.shrink();
    }

    final latestMs = points.last.$1;
    final spots = <FlSpot>[];
    double minVal = double.infinity;
    double maxVal = double.negativeInfinity;

    for (final (ts, value) in points) {
      final minAgo = (ts - latestMs) / 60000.0;
      if (minAgo < -5.2) continue;
      spots.add(FlSpot(minAgo, value));
      minVal = math.min(minVal, value);
      maxVal = math.max(maxVal, value);
    }

    if (spots.length < 2) {
      return const SizedBox.shrink();
    }

    final span = math.max(maxVal - minVal, decimals == 0 ? 4.0 : 0.8);
    final pad = span * 0.25;
    final minY = minVal - pad;
    final maxY = maxVal + pad;
    final yInterval = (maxY - minY) / 2;

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s3),
      child: LineChart(
      LineChartData(
        minX: -5,
        maxX: 0,
        minY: minY,
        maxY: maxY,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: yInterval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: colors.border,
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
              reservedSize: decimals == 0 ? 44 : 52,
              interval: yInterval,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  value.toStringAsFixed(decimals),
                  style: AppText.captionNumeric(colors.textSecondary),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 2.5,
              getTitlesWidget: (value, meta) {
                final String label;
                if (value.abs() < 0.1) {
                  label = 'Şimdi';
                } else if ((value + 5).abs() < 0.1) {
                  label = '-5 dk';
                } else {
                  label = '-2.5 dk';
                }
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s1),
                  child: Text(
                    label,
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
            curveSmoothness: 0.25,
            color: lineColor,
            barWidth: 2.4,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: fillArea,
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
