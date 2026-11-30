import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

@immutable
class AltitudeSample {
  const AltitudeSample({
    required this.timestampMs,
    required this.altitudeM,
    required this.pressureHpa,
  });

  final int timestampMs;
  final double altitudeM;
  final double pressureHpa;
}

@immutable
class AltimeterReading {
  const AltimeterReading({
    required this.altitudeM,
    required this.pressureHpa,
    required this.gpsAltitudeM,
    required this.seaLevelPressureHpa,
    required this.deltaLastMinuteM,
    required this.history,
    required this.isSimulated,
  });

  final double altitudeM;
  final double pressureHpa;
  final double? gpsAltitudeM;
  final double seaLevelPressureHpa;
  final double deltaLastMinuteM;

  /// Last 5 minutes of altitude & pressure samples.
  final List<AltitudeSample> history;
  final bool isSimulated;

  double get minAltitudeM {
    if (history.isEmpty) return altitudeM;
    return history.map((e) => e.altitudeM).reduce(math.min);
  }

  double get maxAltitudeM {
    if (history.isEmpty) return altitudeM;
    return history.map((e) => e.altitudeM).reduce(math.max);
  }

  String get deltaBadgeText {
    final rounded = deltaLastMinuteM.round();
    if (rounded > 0) return 'Son dakikada +$rounded m';
    if (rounded < 0) return 'Son dakikada $rounded m';
    return 'Son dakikada 0 m';
  }
}

class AltimeterController {
  AltimeterController({
    AltimeterReading? initialReading,
    bool autoStart = true,
  }) : reading = ValueNotifier<AltimeterReading>(
          initialReading ?? _buildDefaultReading(),
        ) {
    _history.addAll(reading.value.history);
    _seaLevelPressure = reading.value.seaLevelPressureHpa;
    _smoothPressure = reading.value.pressureHpa;
    _gpsAltitude = reading.value.gpsAltitudeM;
    if (autoStart) {
      start();
    }
  }

  static const int _windowMs = 5 * 60 * 1000; // 5 minutes
  static const double _standardSeaLevelHpa = 1013.25;

  final ValueNotifier<AltimeterReading> reading;
  final List<AltitudeSample> _history = <AltitudeSample>[];

  StreamSubscription<BarometerEvent>? _baroSub;
  StreamSubscription<Position>? _gpsSub;
  Timer? _simTimer;
  Timer? _fallbackTimer;

  bool _hasBarometer = false;
  double _seaLevelPressure = _standardSeaLevelHpa;
  double _smoothPressure = 999.4;
  double? _gpsAltitude;
  int _lastHistoryMs = 0;
  double _simStep = 0.0;

  static double pressureToAltitude(double pressureHpa, double seaLevelHpa) {
    if (pressureHpa <= 0 || seaLevelHpa <= 0) return 0.0;
    return 44330.0 * (1.0 - math.pow(pressureHpa / seaLevelHpa, 0.1903));
  }

  static AltimeterReading _buildDefaultReading() {
    final now = DateTime.now().millisecondsSinceEpoch;
    const baseAltitude = 114.0;
    final samples = List<AltitudeSample>.generate(60, (i) {
      final frac = i / 59.0;
      final alt = baseAltitude +
          frac * 4.5 +
          math.sin(frac * math.pi * 2.5) * 1.6;
      final pressure = _standardSeaLevelHpa *
          math.pow(1.0 - (alt / 44330.0), 1.0 / 0.1903);
      return AltitudeSample(
        timestampMs: now - ((59 - i) * 5000),
        altitudeM: alt,
        pressureHpa: pressure.toDouble(),
      );
    });

    final last = samples.last;
    final oneMinAgo = samples[samples.length - 13];
    return AltimeterReading(
      altitudeM: last.altitudeM,
      pressureHpa: last.pressureHpa,
      gpsAltitudeM: last.altitudeM + 1.8,
      seaLevelPressureHpa: _standardSeaLevelHpa,
      deltaLastMinuteM: last.altitudeM - oneMinAgo.altitudeM,
      history: samples,
      isSimulated: true,
    );
  }

  void start() {
    if (!kIsWeb) {
      try {
        _baroSub = barometerEventStream(
          samplingPeriod: SensorInterval.normalInterval,
        ).listen(
          _onBarometer,
          onError: (_) => _startSimulation(),
        );
      } catch (_) {
        _startSimulation();
      }
      _startGps();

      _fallbackTimer = Timer(const Duration(milliseconds: 1400), () {
        if (!_hasBarometer) {
          _startSimulation();
        }
      });
    } else {
      _startSimulation();
    }
  }

  Future<void> _startGps() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        _gpsSub = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            distanceFilter: 3,
          ),
        ).listen(
          (pos) {
            if (pos.altitude.isFinite && pos.altitude != 0.0) {
              _gpsAltitude = pos.altitude;
            }
          },
          onError: (_) {},
        );
      }
    } catch (_) {
      // GPS altitude remains optional fallback.
    }
  }

  void _onBarometer(BarometerEvent event) {
    if (!event.pressure.isFinite || event.pressure < 300 || event.pressure > 1100) {
      return;
    }
    if (!_hasBarometer) {
      _hasBarometer = true;
      _simTimer?.cancel();
      _simTimer = null;
      _smoothPressure = event.pressure;

      // Re-baseline history around the live barometer reading to avoid artificial cliffs.
      final now = DateTime.now().millisecondsSinceEpoch;
      final baseAlt = pressureToAltitude(event.pressure, _seaLevelPressure);
      _history
        ..clear()
        ..addAll(
          List<AltitudeSample>.generate(24, (i) {
            return AltitudeSample(
              timestampMs: now - ((23 - i) * 12500),
              altitudeM: baseAlt,
              pressureHpa: event.pressure,
            );
          }),
        );
      _lastHistoryMs = now;
      _pushReading(_smoothPressure, isSimulated: false);
      return;
    }

    _smoothPressure += (event.pressure - _smoothPressure) * 0.25;
    _pushReading(_smoothPressure, isSimulated: false);
  }

  void _startSimulation() {
    if (_simTimer != null) return;
    _simTimer = Timer.periodic(const Duration(milliseconds: 1000), (_) {
      _simStep += 0.08;
      final targetAlt =
          118.5 + math.sin(_simStep) * 1.4 + math.cos(_simStep * 0.35) * 0.8;
      final targetPressure = _seaLevelPressure *
          math.pow(1.0 - (targetAlt / 44330.0), 1.0 / 0.1903);
      _smoothPressure += (targetPressure - _smoothPressure) * 0.3;
      _gpsAltitude = targetAlt + 1.5;
      _pushReading(_smoothPressure, isSimulated: true);
    });
  }

  void _pushReading(double pressureHpa, {required bool isSimulated}) {
    final altitude = pressureToAltitude(pressureHpa, _seaLevelPressure);
    final now = DateTime.now().millisecondsSinceEpoch;

    if (now - _lastHistoryMs >= 3000) {
      _lastHistoryMs = now;
      _history.add(
        AltitudeSample(
          timestampMs: now,
          altitudeM: altitude,
          pressureHpa: pressureHpa,
        ),
      );
      final cutoff = now - _windowMs;
      while (_history.length > 2 && _history.first.timestampMs < cutoff) {
        _history.removeAt(0);
      }
    }

    final delta1m = _computeLastMinuteDelta(now, altitude);
    reading.value = AltimeterReading(
      altitudeM: altitude,
      pressureHpa: pressureHpa,
      gpsAltitudeM: _gpsAltitude,
      seaLevelPressureHpa: _seaLevelPressure,
      deltaLastMinuteM: delta1m,
      history: List<AltitudeSample>.unmodifiable(_history),
      isSimulated: isSimulated,
    );
  }

  double _computeLastMinuteDelta(int nowMs, double currentAlt) {
    if (_history.isEmpty) return 0.0;
    final targetMs = nowMs - 60000;
    AltitudeSample closest = _history.first;
    int bestDiff = (closest.timestampMs - targetMs).abs();
    for (final sample in _history) {
      final diff = (sample.timestampMs - targetMs).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        closest = sample;
      }
    }
    return currentAlt - closest.altitudeM;
  }

  void dispose() {
    _fallbackTimer?.cancel();
    _simTimer?.cancel();
    _baroSub?.cancel();
    _gpsSub?.cancel();
    reading.dispose();
  }
}
