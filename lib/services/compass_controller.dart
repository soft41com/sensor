import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

@immutable
class CompassReading {
  const CompassReading({
    required this.heading,
    required this.continuousHeading,
    required this.magneticMicroTesla,
    required this.isSimulated,
  });

  /// Normalized heading in [0, 360).
  final double heading;

  /// Unwrapped continuous heading so 359 -> 0 rotates by +1 without rewinding.
  final double continuousHeading;

  /// Total magnetic field magnitude in microtesla (µT).
  final double magneticMicroTesla;

  final bool isSimulated;

  int get roundedHeading => heading.round() % 360;

  int get oppositeHeading => (roundedHeading + 180) % 360;

  String get directionName {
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
    final index = ((heading + 22.5) ~/ 45) % 8;
    return names[index];
  }

  String get directionShort {
    const codes = <String>['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
    final index = ((heading + 22.5) ~/ 45) % 8;
    return codes[index];
  }

  bool get isMagneticNormal =>
      magneticMicroTesla >= 25.0 && magneticMicroTesla <= 65.0;

  String get accuracyLabel =>
      isMagneticNormal ? 'Dengeli alan' : 'Manyetik parazit';

  CompassReading copyWith({
    double? heading,
    double? continuousHeading,
    double? magneticMicroTesla,
    bool? isSimulated,
  }) {
    return CompassReading(
      heading: heading ?? this.heading,
      continuousHeading: continuousHeading ?? this.continuousHeading,
      magneticMicroTesla: magneticMicroTesla ?? this.magneticMicroTesla,
      isSimulated: isSimulated ?? this.isSimulated,
    );
  }
}

class CompassController {
  CompassController({
    CompassReading? initialReading,
    bool autoStart = true,
  }) : reading = ValueNotifier<CompassReading>(
          initialReading ??
              const CompassReading(
                heading: 38.0,
                continuousHeading: 38.0,
                magneticMicroTesla: 46.2,
                isSimulated: true,
              ),
        ) {
    _continuousAngle = reading.value.continuousHeading;
    if (autoStart) {
      start();
    }
  }

  final ValueNotifier<CompassReading> reading;

  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<MagnetometerEvent>? _magSub;
  Timer? _simTimer;
  Timer? _fallbackTimer;

  double _ax = 0, _ay = 0, _az = 9.81;
  bool _hasHardwareMag = false;
  double _continuousAngle = 38.0;
  double _simPhase = 0.0;

  void start() {
    if (!kIsWeb) {
      try {
        _accelSub = accelerometerEventStream(
          samplingPeriod: SensorInterval.uiInterval,
        ).listen(
          (e) {
            _ax = _ax * 0.8 + e.x * 0.2;
            _ay = _ay * 0.8 + e.y * 0.2;
            _az = _az * 0.8 + e.z * 0.2;
          },
          onError: (_) {},
        );

        _magSub = magnetometerEventStream(
          samplingPeriod: SensorInterval.uiInterval,
        ).listen(
          _onMagnetometer,
          onError: (_) => _startSimulation(),
        );
      } catch (_) {
        _startSimulation();
      }

      // Fall back smoothly if no hardware magnetometer events arrive shortly.
      _fallbackTimer = Timer(const Duration(milliseconds: 1200), () {
        if (!_hasHardwareMag) {
          _startSimulation();
        }
      });
    } else {
      _startSimulation();
    }
  }

  void _onMagnetometer(MagnetometerEvent event) {
    final magnitude = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    if (magnitude < 1.0) return;

    _hasHardwareMag = true;
    _simTimer?.cancel();
    _simTimer = null;

    // Tilt-compensated heading calculation.
    final normG = math.sqrt(_ax * _ax + _ay * _ay + _az * _az);
    double rawHeading;
    if (normG > 1.0) {
      final gx = _ax / normG;
      final gy = _ay / normG;
      final gz = _az / normG;

      final pitch = math.asin((-gx).clamp(-1.0, 1.0));
      final roll = math.atan2(gy, gz);

      final cosP = math.cos(pitch);
      final sinP = math.sin(pitch);
      final cosR = math.cos(roll);
      final sinR = math.sin(roll);

      final xh = event.x * cosP + event.z * sinP;
      final yh = event.x * sinR * sinP +
          event.y * cosR -
          event.z * sinR * cosP;
      rawHeading = (math.atan2(-yh, xh) * 180.0 / math.pi + 360.0) % 360.0;
    } else {
      rawHeading =
          (math.atan2(-event.y, event.x) * 180.0 / math.pi + 360.0) % 360.0;
    }

    _pushHeading(rawHeading, magnitude, isSimulated: false);
  }

  void _startSimulation() {
    if (_simTimer != null) return;
    _simTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      _simPhase += 0.045;
      final target =
          (38.0 + math.sin(_simPhase) * 18.0 + math.cos(_simPhase * 0.4) * 9.0 + 360.0) %
              360.0;
      final mag = 46.2 + math.sin(_simPhase * 0.7) * 1.4;
      _pushHeading(target, mag, isSimulated: true);
    });
  }

  /// Shortest-path angular step preventing 359 -> 0 rewind jumps.
  static double shortestDelta(double fromDeg, double toDeg) {
    return ((toDeg - fromDeg + 540.0) % 360.0) - 180.0;
  }

  void _pushHeading(
    double targetHeading,
    double magMicroTesla, {
    required bool isSimulated,
  }) {
    final currentNormalized = ((_continuousAngle % 360.0) + 360.0) % 360.0;
    final delta = shortestDelta(currentNormalized, targetHeading);
    _continuousAngle += delta * 0.22;
    final normalized = ((_continuousAngle % 360.0) + 360.0) % 360.0;

    reading.value = CompassReading(
      heading: normalized,
      continuousHeading: _continuousAngle,
      magneticMicroTesla: magMicroTesla,
      isSimulated: isSimulated,
    );
  }

  void dispose() {
    _fallbackTimer?.cancel();
    _simTimer?.cancel();
    _accelSub?.cancel();
    _magSub?.cancel();
    reading.dispose();
  }
}
