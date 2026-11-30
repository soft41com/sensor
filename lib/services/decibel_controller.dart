import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum DecibelZone { safe, moderate, loud }

@immutable
class DecibelSample {
  const DecibelSample({
    required this.timestampMs,
    required this.decibel,
  });

  final int timestampMs;
  final double decibel;
}

@immutable
class DecibelReading {
  const DecibelReading({
    required this.needleDb,
    required this.displayDb,
    required this.minDb,
    required this.maxDb,
    required this.avgDb,
    required this.history,
    required this.isSimulated,
  });

  /// Fast-attack, slow-release value driving the arc gauge needle.
  final double needleDb;

  /// Slightly steadier filtered value for crisp numeric display without jitter.
  final double displayDb;

  final double minDb;
  final double maxDb;
  final double avgDb;

  /// Last 30 seconds of live decibel readings.
  final List<DecibelSample> history;
  final bool isSimulated;

  DecibelZone get zone {
    if (needleDb < 60.0) return DecibelZone.safe;
    if (needleDb < 80.0) return DecibelZone.moderate;
    return DecibelZone.loud;
  }

  String get levelLabel {
    if (needleDb < 40.0) return 'Çok sessiz';
    if (needleDb < 60.0) return 'Sessiz ortam';
    if (needleDb < 80.0) return 'Orta seviye';
    if (needleDb < 95.0) return 'Yüksek gürültü';
    return 'Tehlikeli seviye';
  }
}

class DecibelController {
  DecibelController({
    DecibelReading? initialReading,
    bool autoStart = true,
  }) : reading = ValueNotifier<DecibelReading>(
          initialReading ?? _buildDefaultReading(),
        ) {
    final init = reading.value;
    _history.addAll(init.history);
    _needleDb = init.needleDb;
    _displayDb = init.displayDb;
    _minDb = init.minDb;
    _maxDb = init.maxDb;
    _sumDb = init.avgDb * math.max(1, init.history.length);
    _count = math.max(1, init.history.length);
    if (autoStart) {
      start();
    }
  }

  static const MethodChannel _controlChannel =
      MethodChannel('com.sensorkit.sensor_app/decibel_control');
  static const EventChannel _streamChannel =
      EventChannel('com.sensorkit.sensor_app/decibel_stream');

  static const int _windowMs = 30000;

  final ValueNotifier<DecibelReading> reading;
  final List<DecibelSample> _history = <DecibelSample>[];

  StreamSubscription<dynamic>? _micSub;
  Timer? _simTimer;

  double _needleDb = 52.0;
  double _displayDb = 52.0;
  double _minDb = 41.0;
  double _maxDb = 68.0;
  double _sumDb = 0.0;
  int _count = 0;
  int _lastHistoryMs = 0;
  double _simPhase = 0.0;

  static DecibelReading _buildDefaultReading() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final samples = List<DecibelSample>.generate(60, (i) {
      final t = i / 59.0;
      final db = (48.0 +
              math.sin(t * math.pi * 4.5) * 9.0 +
              math.cos(t * math.pi * 1.9) * 5.5)
          .clamp(28.0, 110.0);
      return DecibelSample(
        timestampMs: now - ((59 - i) * 500),
        decibel: db,
      );
    });
    final values = samples.map((e) => e.decibel).toList();
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final avgV = values.reduce((a, b) => a + b) / values.length;
    final last = values.last;

    return DecibelReading(
      needleDb: last,
      displayDb: last,
      minDb: minV,
      maxDb: maxV,
      avgDb: avgV,
      history: samples,
      isSimulated: true,
    );
  }

  Future<void> start() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final hasPermission =
            await _controlChannel.invokeMethod<bool>('hasPermission') ?? false;
        if (hasPermission) {
          _startMicrophoneStream();
          return;
        }
      } catch (_) {
        // Fallback to simulation.
      }
    }
    _startSimulation();
  }

  Future<bool> requestLiveMicrophone() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final granted =
          await _controlChannel.invokeMethod<bool>('requestPermission') ??
              false;
      if (granted) {
        _simTimer?.cancel();
        _simTimer = null;
        _startMicrophoneStream();
        return true;
      }
    } catch (_) {
      // Keep simulation mode.
    }
    return false;
  }

  void _startMicrophoneStream() {
    _micSub?.cancel();
    _micSub = _streamChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (event is num) {
          _pushSample(event.toDouble().clamp(0.0, 120.0), isSimulated: false);
        }
      },
      onError: (_) => _startSimulation(),
    );
  }

  void _startSimulation() {
    if (_simTimer != null) return;
    _simTimer = Timer.periodic(const Duration(milliseconds: 110), (_) {
      _simPhase += 0.09;
      // Natural ambient sound pattern with occasional brief rises into amber/rose.
      final burst = math.max(0.0, math.sin(_simPhase * 0.27)) * 22.0;
      final ripple = math.sin(_simPhase * 1.4) * 5.5 + math.cos(_simPhase * 2.3) * 3.0;
      final raw = (45.0 + burst + ripple).clamp(24.0, 108.0);
      _pushSample(raw, isSimulated: true);
    });
  }

  void _pushSample(double rawDb, {required bool isSimulated}) {
    // Fast attack, slow release smoothing for the needle.
    final needleAlpha = rawDb > _needleDb ? 0.44 : 0.13;
    _needleDb += (rawDb - _needleDb) * needleAlpha;

    // Gentle low-pass filter for stable digital readout without jitter.
    final displayAlpha = rawDb > _displayDb ? 0.26 : 0.12;
    _displayDb += (rawDb - _displayDb) * displayAlpha;

    _minDb = math.min(_minDb, _needleDb);
    _maxDb = math.max(_maxDb, _needleDb);
    _sumDb += _needleDb;
    _count++;

    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastHistoryMs >= 300) {
      _lastHistoryMs = now;
      _history.add(DecibelSample(timestampMs: now, decibel: _needleDb));
      final cutoff = now - _windowMs;
      while (_history.length > 2 && _history.first.timestampMs < cutoff) {
        _history.removeAt(0);
      }
    }

    reading.value = DecibelReading(
      needleDb: _needleDb,
      displayDb: _displayDb,
      minDb: _minDb,
      maxDb: _maxDb,
      avgDb: _sumDb / _count,
      history: List<DecibelSample>.unmodifiable(_history),
      isSimulated: isSimulated,
    );
  }

  void resetStats() {
    _minDb = _needleDb;
    _maxDb = _needleDb;
    _sumDb = _needleDb;
    _count = 1;
    reading.value = DecibelReading(
      needleDb: _needleDb,
      displayDb: _displayDb,
      minDb: _minDb,
      maxDb: _maxDb,
      avgDb: _needleDb,
      history: reading.value.history,
      isSimulated: reading.value.isSimulated,
    );
  }

  void dispose() {
    _simTimer?.cancel();
    _micSub?.cancel();
    reading.dispose();
  }
}
