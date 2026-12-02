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
              // Primary altitude value + calibration controls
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

                      final bool needsCalibration =
                          reading.source == AltimeterSource.hardwareBarometer &&
                              !reading.isCalibrated;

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
                                reading.sourceTitle,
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
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: AppSpacing.s2,
                              runSpacing: AppSpacing.s2,
                              children: <Widget>[
                                StatusBadge(
                                  icon: reading.isCalibrated
                                      ? Icons.verified_rounded
                                      : Icons.tune_rounded,
                                  label: needsCalibration
                                      ? 'Kalibrasyon önerilir'
                                      : reading.calibrationLabel,
                                  tone: reading.isCalibrated
                                      ? BadgeTone.positive
                                      : (needsCalibration
                                          ? BadgeTone.warning
                                          : BadgeTone.neutral),
                                ),
                              ],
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
                          if (reading.calibrationFeedback != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.s1),
                            Center(
                              child: Text(
                                reading.calibrationFeedback!,
                                style: AppText.caption(colors.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.s4),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: AppSpacing.s2,
                            runSpacing: AppSpacing.s2,
                            children: <Widget>[
                              FilledButton.icon(
                                onPressed: reading.isCalibrating
                                    ? null
                                    : () => controller.calibrateAutomatically(
                                          requestPermission: true,
                                        ),
                                icon: reading.isCalibrating
                                    ? const SizedBox(
                                        width: AppSpacing.iconSm,
                                        height: AppSpacing.iconSm,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.my_location_rounded,
                                        size: AppSpacing.iconMd,
                                      ),
                                label: Text(
                                  reading.isCalibrating
                                      ? 'Kalibre ediliyor...'
                                      : 'Otomatik kalibre et',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _showManualCalibrationSheet(
                                  context,
                                  reading,
                                ),
                                icon: const Icon(
                                  Icons.tune_rounded,
                                  size: AppSpacing.iconMd,
                                ),
                                label: const Text('Elle kalibre et'),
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
              // 5-minute altitude & pressure charts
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
                    final baroSubtitle = reading.source ==
                            AltimeterSource.hardwareBarometer
                        ? (reading.hardwareSensorName ?? 'Dahili barometre')
                        : (reading.isSimulated
                            ? 'Örnek barometre verisi'
                            : 'Tahmini basınç');

                    return InfoCardGrid(
                      items: <InfoMetricItem>[
                        InfoMetricItem(
                          icon: Icons.speed_rounded,
                          label: 'Atmosfer basıncı',
                          value: reading.pressureHpa.toStringAsFixed(1),
                          unit: 'hPa',
                          iconColor: colors.positive,
                          subtitle: baroSubtitle,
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
                              ? (reading.gpsIsMsl
                                  ? 'Deniz seviyesi (MSL)'
                                  : 'Uydu referansı')
                              : 'Konum izni bekleniyor',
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

  Future<void> _showManualCalibrationSheet(
    BuildContext context,
    AltimeterReading reading,
  ) async {
    final altitudeTextController = TextEditingController(
      text: reading.altitudeM.round().toString(),
    );
    final qnhTextController = TextEditingController(
      text: reading.seaLevelPressureHpa.toStringAsFixed(1),
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColorTokens.of(context).surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (sheetContext) {
        final colors = AppColorTokens.of(sheetContext);
        final viewInsets = MediaQuery.viewInsetsOf(sheetContext);

        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s4,
            AppSpacing.s4,
            AppSpacing.s4 + viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Altimetre kalibrasyonu',
                  style: AppText.title(colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.s2),
                Text(
                  'Hava basıncı gün içinde değiştiği için dahili barometre yerel deniz seviyesi basıncına (QNH) göre kalibre edildiğinde gerçek rakımı gösterir.',
                  style: AppText.secondary(colors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.s4),
                TextField(
                  controller: altitudeTextController,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                  style: AppText.body(colors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Bulunduğunuz bilinen rakım (m)',
                    hintText: 'Örn. 35',
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.buttonBorder,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s3),
                FilledButton.icon(
                  onPressed: () {
                    final parsed = double.tryParse(
                      altitudeTextController.text.trim().replaceAll(',', '.'),
                    );
                    if (parsed != null) {
                      controller.calibrateWithKnownAltitude(parsed);
                      Navigator.of(sheetContext).pop();
                    }
                  },
                  icon: const Icon(Icons.check_rounded, size: AppSpacing.iconMd),
                  label: const Text('Bilinen rakımla kalibre et'),
                ),
                const SizedBox(height: AppSpacing.s4),
                Divider(color: colors.border, height: AppSpacing.borderWidth),
                const SizedBox(height: AppSpacing.s4),
                TextField(
                  controller: qnhTextController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: AppText.body(colors.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Deniz seviyesi basıncı / QNH (hPa)',
                    hintText: 'Örn. 1024.5',
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.buttonBorder,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s3),
                Wrap(
                  spacing: AppSpacing.s2,
                  runSpacing: AppSpacing.s2,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: () {
                        final parsed = double.tryParse(
                          qnhTextController.text.trim().replaceAll(',', '.'),
                        );
                        if (parsed != null && parsed >= 870 && parsed <= 1085) {
                          controller.calibrateWithSeaLevelPressure(parsed);
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      icon: const Icon(
                        Icons.speed_rounded,
                        size: AppSpacing.iconMd,
                      ),
                      label: const Text('Basıncı uygula'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        controller.resetToStandardPressure();
                        Navigator.of(sheetContext).pop();
                      },
                      icon: const Icon(
                        Icons.restart_alt_rounded,
                        size: AppSpacing.iconMd,
                      ),
                      label: const Text('1013.3 hPa sıfırla'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    altitudeTextController.dispose();
    qnhTextController.dispose();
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
