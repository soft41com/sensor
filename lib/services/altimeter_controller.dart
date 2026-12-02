import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AltimeterSource {
  hardwareBarometer,
  gpsMsl,
  simulation,
}

enum CalibrationSource {
  standard,
  weatherQnh,
  gpsMsl,
  manual,
}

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
    required this.gpsIsMsl,
    required this.seaLevelPressureHpa,
    required this.deltaLastMinuteM,
    required this.history,
    required this.source,
    required this.calibrationSource,
    required this.hardwareSensorName,
    required this.isCalibrating,
    this.calibrationFeedback,
  });

  final double altitudeM;
  final double pressureHpa;
  final double? gpsAltitudeM;
  final bool gpsIsMsl;
  final double seaLevelPressureHpa;
  final double deltaLastMinuteM;

  /// Last 5 minutes of altitude & pressure samples.
  final List<AltitudeSample> history;
  final AltimeterSource source;
  final CalibrationSource calibrationSource;
  final String? hardwareSensorName;
  final bool isCalibrating;
  final String? calibrationFeedback;

  bool get isSimulated => source == AltimeterSource.simulation;

  bool get isCalibrated => calibrationSource != CalibrationSource.standard;

  double get minAltitudeM {
    if (history.isEmpty) return altitudeM;
    return history.map((e) => e.altitudeM).reduce(math.min);
  }

  double get maxAltitudeM {
    if (history.isEmpty) return altitudeM;
    return history.map((e) => e.altitudeM).reduce(math.max);
  }

  String get sourceTitle => switch (source) {
        AltimeterSource.hardwareBarometer => 'Dahili altimetre',
        AltimeterSource.gpsMsl => gpsIsMsl ? 'GPS rakımı (MSL)' : 'GPS rakımı',
        AltimeterSource.simulation => 'Örnek rakım verisi',
      };

  String get calibrationLabel => switch (calibrationSource) {
        CalibrationSource.weatherQnh => 'Yerel QNH kalibreli',
        CalibrationSource.gpsMsl => 'GPS MSL kalibreli',
        CalibrationSource.manual => 'Elle kalibreli',
        CalibrationSource.standard => 'Standart basınç (kalibresiz)',
      };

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
    final init = reading.value;
    _history.addAll(init.history);
    _seaLevelPressure = init.seaLevelPressureHpa;
    _smoothPressure = init.pressureHpa;
    _gpsAltitude = init.gpsAltitudeM;
    _gpsIsMsl = init.gpsIsMsl;
    _source = init.source;
    _calibrationSource = init.calibrationSource;
    _hardwareSensorName = init.hardwareSensorName;
    if (autoStart) {
      start();
    }
  }

  static const MethodChannel _altimeterChannel =
      MethodChannel('com.sensorkit.sensor_app/altimeter');

  static const int _windowMs = 5 * 60 * 1000; // 5 minutes
  static const double standardSeaLevelHpa = 1013.25;
  static const double _barometricExponent = 5.255;

  static const String _prefQnhKey = 'altimeter_qnh_hpa';
  static const String _prefCalSourceKey = 'altimeter_cal_source';
  static const String _prefCalTimeKey = 'altimeter_cal_time_ms';

  final ValueNotifier<AltimeterReading> reading;
  final List<AltitudeSample> _history = <AltitudeSample>[];

  StreamSubscription<BarometerEvent>? _baroSub;
  StreamSubscription<Position>? _gpsSub;
  Timer? _simTimer;
  Timer? _fallbackTimer;

  bool _started = false;
  bool _hasBarometer = false;
  bool _deviceReportedBarometer = false;
  bool _autoCalibrationAttempted = false;
  bool _isCalibrating = false;
  bool _gpsIsMsl = false;
  String? _hardwareSensorName;
  String? _calibrationFeedback;

  AltimeterSource _source = AltimeterSource.simulation;
  CalibrationSource _calibrationSource = CalibrationSource.standard;
  double _seaLevelPressure = standardSeaLevelHpa;
  double _smoothPressure = 999.4;
  double? _gpsAltitude;
  int _lastHistoryMs = 0;
  double _simStep = 0.0;

  /// Matches Android SensorManager.getAltitude(p0, p).
  static double pressureToAltitude(double pressureHpa, double seaLevelHpa) {
    if (pressureHpa <= 0 || seaLevelHpa <= 0) return 0.0;
    return 44330.0 *
        (1.0 - math.pow(pressureHpa / seaLevelHpa, 1.0 / _barometricExponent));
  }

  /// Computes local sea-level pressure (QNH) from measured pressure and known altitude.
  static double seaLevelFromKnownAltitude(
    double measuredPressureHpa,
    double knownAltitudeM,
  ) {
    final ratio = (1.0 - (knownAltitudeM / 44330.0)).clamp(0.1, 1.5);
    return (measuredPressureHpa / math.pow(ratio, _barometricExponent))
        .clamp(870.0, 1085.0);
  }

  static AltimeterReading _buildDefaultReading() {
    final now = DateTime.now().millisecondsSinceEpoch;
    const baseAltitude = 114.0;
    final samples = List<AltitudeSample>.generate(60, (i) {
      final frac = i / 59.0;
      final alt = baseAltitude +
          frac * 4.5 +
          math.sin(frac * math.pi * 2.5) * 1.6;
      final pressure = standardSeaLevelHpa *
          math.pow(1.0 - (alt / 44330.0), _barometricExponent);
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
      gpsIsMsl: true,
      seaLevelPressureHpa: standardSeaLevelHpa,
      deltaLastMinuteM: last.altitudeM - oneMinAgo.altitudeM,
      history: samples,
      source: AltimeterSource.simulation,
      calibrationSource: CalibrationSource.standard,
      hardwareSensorName: null,
      isCalibrating: false,
    );
  }

  Future<void> start() async {
    _started = true;
    await _loadSavedCalibration();

    if (kIsWeb) {
      _startSimulation();
      return;
    }

    await _queryAndroidHardwareInfo();

    // Priority 1: Always listen to built-in hardware barometer/altimeter first.
    try {
      _baroSub = barometerEventStream(
        samplingPeriod: SensorInterval.normalInterval,
      ).listen(
        _onBarometer,
        onError: (_) => _handleNoBarometer(),
      );
    } catch (_) {
      _handleNoBarometer();
    }

    // Start passive GPS MSL stream if permission is already granted.
    unawaited(_startGpsIfPermitted());

    _fallbackTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!_hasBarometer) {
        _handleNoBarometer();
      }
    });
  }

  Future<void> _loadSavedCalibration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedQnh = prefs.getDouble(_prefQnhKey);
      final savedSource = prefs.getString(_prefCalSourceKey);
      final savedTime = prefs.getInt(_prefCalTimeKey) ?? 0;
      if (savedQnh != null && savedQnh >= 870.0 && savedQnh <= 1085.0) {
        final parsed = _parseCalibrationSource(savedSource);
        final ageMs = DateTime.now().millisecondsSinceEpoch - savedTime;
        // Weather / GPS QNH stays fresh for 6 hours; manual stays until changed.
        final isFresh = parsed == CalibrationSource.manual ||
            ageMs < const Duration(hours: 6).inMilliseconds;
        if (parsed != CalibrationSource.standard && isFresh) {
          _seaLevelPressure = savedQnh;
          _calibrationSource = parsed;
        }
      }
    } catch (_) {
      // Ignore storage errors.
    }
  }

  Future<void> _saveCalibration(
    double qnhHpa,
    CalibrationSource source,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefQnhKey, qnhHpa);
      await prefs.setString(_prefCalSourceKey, source.name);
      await prefs.setInt(
        _prefCalTimeKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  Future<void> _queryAndroidHardwareInfo() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final info = await _altimeterChannel
          .invokeMapMethod<String, dynamic>('getHardwareInfo');
      if (info != null) {
        _deviceReportedBarometer = info['hasBarometer'] == true;
        final name = (info['sensorName'] as String?)?.trim();
        if (name != null && name.isNotEmpty) {
          _hardwareSensorName = name;
        }
      }
    } catch (_) {
      // MethodChannel unavailable (e.g. unit test environment).
    }
  }

  void _handleNoBarometer() {
    if (_hasBarometer || _deviceReportedBarometer) return;
    // Priority 2: GPS MSL if available, otherwise Priority 3: simulation.
    if (_gpsAltitude != null) {
      _source = AltimeterSource.gpsMsl;
      _emitCurrentState();
    } else {
      _startSimulation();
    }
  }

  Future<void> _startGpsIfPermitted() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse) {
        _attachGpsStream();
        // Auto-calibrate silently on startup if uncalibrated and permission already granted.
        if (_calibrationSource == CalibrationSource.standard &&
            !_autoCalibrationAttempted) {
          _autoCalibrationAttempted = true;
          unawaited(calibrateAutomatically(requestPermission: false));
        }
      }
    } catch (_) {
      // Optional GPS stream.
    }
  }

  void _attachGpsStream() {
    if (_gpsSub != null) return;
    _gpsSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2,
      ),
    ).listen(
      (pos) => unawaited(_handlePositionUpdate(pos)),
      onError: (_) {},
    );
  }

  Future<void> _handlePositionUpdate(Position pos) async {
    if (!pos.altitude.isFinite) return;
    final msl = await _convertToMsl(pos.latitude, pos.longitude, pos.altitude);
    if (msl != null) {
      _gpsAltitude = msl;
      _gpsIsMsl = true;
    } else if (pos.altitude != 0.0) {
      _gpsAltitude = pos.altitude;
      _gpsIsMsl = false;
    }

    // Use GPS MSL as primary altitude ONLY when device lacks hardware barometer.
    if (!_hasBarometer && !_deviceReportedBarometer && _gpsAltitude != null) {
      _simTimer?.cancel();
      _simTimer = null;
      _source = AltimeterSource.gpsMsl;
      _pushGpsOnlyAltitude(_gpsAltitude!);
    } else {
      _emitCurrentState();
    }
  }

  Future<double?> _convertToMsl(
    double latitude,
    double longitude,
    double ellipsoidalAltitude,
  ) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      final result = await _altimeterChannel.invokeMethod<double>(
        'convertToMsl',
        <String, double>{
          'latitude': latitude,
          'longitude': longitude,
          'altitude': ellipsoidalAltitude,
        },
      );
      if (result != null && result.isFinite) {
        return result;
      }
    } catch (_) {
      // Fall back if AltitudeConverter is unavailable on API < 34.
    }
    return null;
  }

  /// Called once when the Altimeter screen is opened; triggers automatic QNH
  /// calibration if the hardware barometer is still on standard 1013.25 hPa.
  Future<void> ensureInitialCalibration() async {
    if (!_started ||
        _autoCalibrationAttempted ||
        _calibrationSource != CalibrationSource.standard ||
        kIsWeb) {
      return;
    }
    _autoCalibrationAttempted = true;
    await calibrateAutomatically(requestPermission: true);
  }

  /// Automatically calibrates the built-in hardware barometer using local
  /// meteorological sea-level pressure (QNH) for the current coordinates, with
  /// Android 14+ native MSL GPS altitude as offline fallback.
  Future<bool> calibrateAutomatically({bool requestPermission = true}) async {
    if (_isCalibrating || kIsWeb) return false;
    _isCalibrating = true;
    _calibrationFeedback = 'Yerel deniz seviyesi basıncı alınıyor...';
    _emitCurrentState();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _calibrationFeedback =
            'Konum servisi kapalı. Elle rakım girerek kalibre edebilirsiniz.';
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _calibrationFeedback =
            'Konum izni gerekli. İsterseniz elle rakım girerek kalibre edebilirsiniz.';
        return false;
      }

      _attachGpsStream();

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (_) {
        position = await Geolocator.getLastKnownPosition();
      }

      if (position == null) {
        _calibrationFeedback =
            'Konum alınamadı. Açık alanda tekrar deneyin veya elle kalibre edin.';
        return false;
      }

      // Compute true MSL GPS altitude via Android 14+ AltitudeConverter.
      final mslAltitude = await _convertToMsl(
        position.latitude,
        position.longitude,
        position.altitude,
      );
      if (mslAltitude != null) {
        _gpsAltitude = mslAltitude;
        _gpsIsMsl = true;
      } else if (position.altitude.isFinite && position.altitude != 0.0) {
        _gpsAltitude = position.altitude;
        _gpsIsMsl = false;
      }

      // 1. Try real-time local sea-level pressure (QNH) for exact indoor/outdoor accuracy.
      final weatherQnh = await _fetchLocalSeaLevelPressure(
        position.latitude,
        position.longitude,
      );
      if (weatherQnh != null) {
        await _applyNewSeaLevelPressure(
          weatherQnh,
          CalibrationSource.weatherQnh,
          feedback:
              'Yerel basınçla kalibre edildi (${weatherQnh.toStringAsFixed(1)} hPa)',
        );
        return true;
      }

      // 2. Offline fallback: calibrate barometer from Android native MSL GPS altitude.
      if (_hasBarometer && mslAltitude != null) {
        final derivedQnh = seaLevelFromKnownAltitude(
          _smoothPressure,
          mslAltitude,
        );
        await _applyNewSeaLevelPressure(
          derivedQnh,
          CalibrationSource.gpsMsl,
          feedback:
              'GPS MSL (${mslAltitude.round()} m) ile kalibre edildi',
        );
        return true;
      }

      _calibrationFeedback =
          'Yerel basınç alınamadı. Elle rakım girerek kalibre edebilirsiniz.';
      return false;
    } catch (_) {
      _calibrationFeedback =
          'Otomatik kalibrasyon tamamlanamadı. Elle kalibre edebilirsiniz.';
      return false;
    } finally {
      _isCalibrating = false;
      _emitCurrentState();
    }
  }

  /// Calibrates the built-in hardware barometer using a user-supplied known altitude.
  Future<void> calibrateWithKnownAltitude(double knownAltitudeM) async {
    final pressure = _smoothPressure;
    if (!pressure.isFinite || pressure < 300 || pressure > 1100) return;
    final qnh = seaLevelFromKnownAltitude(pressure, knownAltitudeM);
    await _applyNewSeaLevelPressure(
      qnh,
      CalibrationSource.manual,
      feedback: 'Bilinen rakım (${knownAltitudeM.round()} m) ile kalibre edildi',
    );
  }

  /// Calibrates the built-in hardware barometer using a known sea-level pressure (QNH).
  Future<void> calibrateWithSeaLevelPressure(double qnhHpa) async {
    final safeQnh = qnhHpa.clamp(870.0, 1085.0);
    await _applyNewSeaLevelPressure(
      safeQnh,
      CalibrationSource.manual,
      feedback: 'Referans basınç ${safeQnh.toStringAsFixed(1)} hPa olarak ayarlandı',
    );
  }

  /// Resets calibration back to standard atmosphere (1013.25 hPa).
  Future<void> resetToStandardPressure() async {
    await _applyNewSeaLevelPressure(
      standardSeaLevelHpa,
      CalibrationSource.standard,
      feedback: 'Standart deniz seviyesi basıncına (1013.3 hPa) sıfırlandı',
    );
  }

  Future<void> _applyNewSeaLevelPressure(
    double newQnhHpa,
    CalibrationSource newSource, {
    required String feedback,
  }) async {
    _seaLevelPressure = newQnhHpa;
    _calibrationSource = newSource;
    _calibrationFeedback = feedback;

    // Re-project existing 5-minute history samples so the chart shifts cleanly without cliffs.
    for (int i = 0; i < _history.length; i++) {
      final sample = _history[i];
      _history[i] = AltitudeSample(
        timestampMs: sample.timestampMs,
        altitudeM: pressureToAltitude(sample.pressureHpa, _seaLevelPressure),
        pressureHpa: sample.pressureHpa,
      );
    }

    await _saveCalibration(newQnhHpa, newSource);
    _emitCurrentState();
  }

  Future<double?> _fetchLocalSeaLevelPressure(
    double latitude,
    double longitude,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.https(
        'api.open-meteo.com',
        '/v1/forecast',
        <String, String>{
          'latitude': latitude.toStringAsFixed(4),
          'longitude': longitude.toStringAsFixed(4),
          'current': 'pressure_msl',
        },
      );
      final request = await client.getUrl(uri).timeout(
            const Duration(seconds: 4),
          );
      final response = await request.close().timeout(
            const Duration(seconds: 4),
          );
      if (response.statusCode != HttpStatus.ok) return null;

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final current = decoded['current'];
        if (current is Map<String, dynamic>) {
          final value = current['pressure_msl'];
          if (value is num) {
            final qnh = value.toDouble();
            if (qnh >= 870.0 && qnh <= 1085.0) {
              return qnh;
            }
          }
        }
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  void _onBarometer(BarometerEvent event) {
    if (!event.pressure.isFinite ||
        event.pressure < 300 ||
        event.pressure > 1100) {
      return;
    }
    if (!_hasBarometer) {
      _hasBarometer = true;
      _source = AltimeterSource.hardwareBarometer;
      _simTimer?.cancel();
      _simTimer = null;
      _smoothPressure = event.pressure;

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
      _pushReading(_smoothPressure, source: AltimeterSource.hardwareBarometer);
      return;
    }

    _smoothPressure += (event.pressure - _smoothPressure) * 0.25;
    _pushReading(_smoothPressure, source: AltimeterSource.hardwareBarometer);
  }

  void _pushGpsOnlyAltitude(double altitudeM) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final estimatedPressure = _seaLevelPressure *
        math.pow(1.0 - (altitudeM / 44330.0), _barometricExponent);
    _smoothPressure = estimatedPressure.toDouble();

    if (_history.isEmpty || _source != AltimeterSource.gpsMsl) {
      _history
        ..clear()
        ..addAll(
          List<AltitudeSample>.generate(12, (i) {
            return AltitudeSample(
              timestampMs: now - ((11 - i) * 25000),
              altitudeM: altitudeM,
              pressureHpa: _smoothPressure,
            );
          }),
        );
      _lastHistoryMs = now;
    } else if (now - _lastHistoryMs >= 3000) {
      _lastHistoryMs = now;
      _history.add(
        AltitudeSample(
          timestampMs: now,
          altitudeM: altitudeM,
          pressureHpa: _smoothPressure,
        ),
      );
      final cutoff = now - _windowMs;
      while (_history.length > 2 && _history.first.timestampMs < cutoff) {
        _history.removeAt(0);
      }
    }

    final delta1m = _computeLastMinuteDelta(now, altitudeM);
    reading.value = AltimeterReading(
      altitudeM: altitudeM,
      pressureHpa: _smoothPressure,
      gpsAltitudeM: altitudeM,
      gpsIsMsl: _gpsIsMsl,
      seaLevelPressureHpa: _seaLevelPressure,
      deltaLastMinuteM: delta1m,
      history: List<AltitudeSample>.unmodifiable(_history),
      source: AltimeterSource.gpsMsl,
      calibrationSource: _calibrationSource,
      hardwareSensorName: _hardwareSensorName,
      isCalibrating: _isCalibrating,
      calibrationFeedback: _calibrationFeedback,
    );
  }

  void _startSimulation() {
    if (_simTimer != null) return;
    _source = AltimeterSource.simulation;
    _simTimer = Timer.periodic(const Duration(milliseconds: 1000), (_) {
      _simStep += 0.08;
      final targetAlt =
          118.5 + math.sin(_simStep) * 1.4 + math.cos(_simStep * 0.35) * 0.8;
      final targetPressure = _seaLevelPressure *
          math.pow(1.0 - (targetAlt / 44330.0), _barometricExponent);
      _smoothPressure += (targetPressure - _smoothPressure) * 0.3;
      _gpsAltitude = targetAlt + 1.5;
      _gpsIsMsl = true;
      _pushReading(_smoothPressure, source: AltimeterSource.simulation);
    });
  }

  void _pushReading(double pressureHpa, {required AltimeterSource source}) {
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
      gpsIsMsl: _gpsIsMsl,
      seaLevelPressureHpa: _seaLevelPressure,
      deltaLastMinuteM: delta1m,
      history: List<AltitudeSample>.unmodifiable(_history),
      source: source,
      calibrationSource: _calibrationSource,
      hardwareSensorName: _hardwareSensorName,
      isCalibrating: _isCalibrating,
      calibrationFeedback: _calibrationFeedback,
    );
  }

  void _emitCurrentState() {
    final currentAltitude = _source == AltimeterSource.gpsMsl && _gpsAltitude != null
        ? _gpsAltitude!
        : pressureToAltitude(_smoothPressure, _seaLevelPressure);
    final now = DateTime.now().millisecondsSinceEpoch;
    reading.value = AltimeterReading(
      altitudeM: currentAltitude,
      pressureHpa: _smoothPressure,
      gpsAltitudeM: _gpsAltitude,
      gpsIsMsl: _gpsIsMsl,
      seaLevelPressureHpa: _seaLevelPressure,
      deltaLastMinuteM: _computeLastMinuteDelta(now, currentAltitude),
      history: List<AltitudeSample>.unmodifiable(_history),
      source: _source,
      calibrationSource: _calibrationSource,
      hardwareSensorName: _hardwareSensorName,
      isCalibrating: _isCalibrating,
      calibrationFeedback: _calibrationFeedback,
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

  static CalibrationSource _parseCalibrationSource(String? value) {
    return switch (value) {
      'weatherQnh' => CalibrationSource.weatherQnh,
      'gpsMsl' => CalibrationSource.gpsMsl,
      'manual' => CalibrationSource.manual,
      _ => CalibrationSource.standard,
    };
  }

  void dispose() {
    _fallbackTimer?.cancel();
    _simTimer?.cancel();
    _baroSub?.cancel();
    _gpsSub?.cancel();
    reading.dispose();
  }
}
