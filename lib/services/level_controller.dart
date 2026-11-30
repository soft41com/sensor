import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

enum LevelStatus { level, slightTilt, tilted }

@immutable
class LevelSample {
  const LevelSample({
    required this.timestampMs,
    required this.roll,
    required this.pitch,
  });

  final int timestampMs;
  final double roll;
  final double pitch;
}

@immutable
class LevelReading {
  const LevelReading({
    required this.roll,
    required this.pitch,
    required this.history,
    required this.isCalibrated,
    required this.isSimulated,
  });

  /// Left-right tilt in degrees (sağ-sol).
  final double roll;

  /// Front-back tilt in degrees (ön-arka).
  final double pitch;

  /// Last 10 seconds of roll/pitch history.
  final List<LevelSample> history;

  final bool isCalibrated;
  final bool isSimulated;

  double get totalTilt => math.sqrt(roll * roll + pitch * pitch);

  LevelStatus get status {
    final t = totalTilt;
    if (t <= 1.0) return LevelStatus.level;
    if (t <= 5.0) return LevelStatus.slightTilt;
    return LevelStatus.tilted;
  }

  bool get isLevel => status == LevelStatus.level;

  String get statusLabel => switch (status) {
        LevelStatus.level => 'Düz yüzey',
        LevelStatus.slightTilt => 'Hafif eğimli',
        LevelStatus.tilted => 'Eğimli yüzey',
      };
}

class LevelController {
  LevelController({
    LevelReading? initialReading,
    bool autoStart = true,
  }) : reading = ValueNotifier<LevelReading>(
          initialReading ?? _buildDefaultReading(),
        ) {
    _history.addAll(reading.value.history);
    _smoothRoll = reading.value.roll;
    _smoothPitch = reading.value.pitch;
    if (autoStart) {
      start();
    }
  }

  static const int _windowMs = 10000;

  final ValueNotifier<LevelReading> reading;
  final List<LevelSample> _history = <LevelSample>[];

  StreamSubscription<AccelerometerEvent>? _accelSub;
  Timer? _simTimer;
  Timer? _fallbackTimer;

  bool _hasHardware = false;
  double _rawRoll = 0.0;
  double _rawPitch = 0.0;
  double _zeroRoll = 0.0;
  double _zeroPitch = 0.0;
  double _smoothRoll = 0.0;
  double _smoothPitch = 0.0;
  int _lastHistoryMs = 0;
  double _simPhase = 0.0;

  static LevelReading _buildDefaultReading() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final samples = List<LevelSample>.generate(40, (i) {
      final t = i / 39.0;
      final roll = 0.4 + math.sin(t * math.pi * 2.2) * 1.4;
      final pitch = -0.3 + math.cos(t * math.pi * 1.7) * 1.1;
      return LevelSample(
        timestampMs: now - ((39 - i) * 250),
        roll: roll,
        pitch: pitch,
      );
    });
    final last = samples.last;
    return LevelReading(
      roll: last.roll,
      pitch: last.pitch,
      history: samples,
      isCalibrated: false,
      isSimulated: true,
    );
  }

  void start() {
    if (!kIsWeb) {
      try {
        _accelSub = accelerometerEventStream(
          samplingPeriod: SensorInterval.uiInterval,
        ).listen(
          _onAccelerometer,
          onError: (_) => _startSimulation(),
        );
      } catch (_) {
        _startSimulation();
      }
      _fallbackTimer = Timer(const Duration(milliseconds: 1200), () {
        if (!_hasHardware) {
          _startSimulation();
        }
      });
    } else {
      _startSimulation();
    }
  }

  void _onAccelerometer(AccelerometerEvent event) {
    final norm = math.sqrt(
      event.x * event.x + event.y * event.y + event.z * event.z,
    );
    if (norm < 1.0) return;

    _hasHardware = true;
    _simTimer?.cancel();
    _simTimer = null;

    _rawRoll = math.atan2(event.x, event.z) * 180.0 / math.pi;
    _rawPitch = math.atan2(
          event.y,
          math.sqrt(event.x * event.x + event.z * event.z),
        ) *
        180.0 /
        math.pi;

    _pushTilt(
      (_rawRoll - _zeroRoll).clamp(-45.0, 45.0),
      (_rawPitch - _zeroPitch).clamp(-45.0, 45.0),
      isSimulated: false,
    );
  }

  void _startSimulation() {
    if (_simTimer != null) return;
    _simTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _simPhase += 0.055;
      // Gently oscillates through level (0°) and slight tilt so users see the emerald pulse.
      final envelope = (math.sin(_simPhase * 0.35) + 0.35).clamp(0.0, 1.35);
      _rawRoll = math.sin(_simPhase) * 2.6 * envelope;
      _rawPitch = math.cos(_simPhase * 0.8) * 1.9 * envelope;
      _pushTilt(
        (_rawRoll - _zeroRoll).clamp(-45.0, 45.0),
        (_rawPitch - _zeroPitch).clamp(-45.0, 45.0),
        isSimulated: true,
      );
    });
  }

  void _pushTilt(double targetRoll, double targetPitch, {required bool isSimulated}) {
    _smoothRoll += (targetRoll - _smoothRoll) * 0.24;
    _smoothPitch += (targetPitch - _smoothPitch) * 0.24;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastHistoryMs >= 200) {
      _lastHistoryMs = now;
      _history.add(
        LevelSample(
          timestampMs: now,
          roll: _smoothRoll,
          pitch: _smoothPitch,
        ),
      );
      final cutoff = now - _windowMs;
      while (_history.length > 2 && _history.first.timestampMs < cutoff) {
        _history.removeAt(0);
      }
    }

    reading.value = LevelReading(
      roll: _smoothRoll,
      pitch: _smoothPitch,
      history: List<LevelSample>.unmodifiable(_history),
      isCalibrated: _zeroRoll != 0.0 || _zeroPitch != 0.0,
      isSimulated: isSimulated,
    );
  }

  void calibrateZero() {
    _zeroRoll = _rawRoll;
    _zeroPitch = _rawPitch;
    _smoothRoll = 0.0;
    _smoothPitch = 0.0;
    reading.value = LevelReading(
      roll: 0.0,
      pitch: 0.0,
      history: reading.value.history,
      isCalibrated: true,
      isSimulated: reading.value.isSimulated,
    );
  }

  void resetCalibration() {
    _zeroRoll = 0.0;
    _zeroPitch = 0.0;
    reading.value = LevelReading(
      roll: _smoothRoll,
      pitch: _smoothPitch,
      history: reading.value.history,
      isCalibrated: false,
      isSimulated: reading.value.isSimulated,
    );
  }

  void dispose() {
    _fallbackTimer?.cancel();
    _simTimer?.cancel();
    _accelSub?.cancel();
    reading.dispose();
  }
}
