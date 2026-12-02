import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sensor_app/main.dart';
import 'package:sensor_app/services/altimeter_controller.dart';
import 'package:sensor_app/services/compass_controller.dart';
import 'package:sensor_app/services/decibel_controller.dart';
import 'package:sensor_app/services/level_controller.dart';
import 'package:sensor_app/services/sensor_bundle.dart';
import 'package:sensor_app/theme/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

SensorBundle _createDeterministicBundle() {
  return SensorBundle(
    compass: CompassController(
      autoStart: false,
      initialReading: const CompassReading(
        heading: 42.0,
        continuousHeading: 42.0,
        magneticMicroTesla: 46.8,
        isSimulated: false,
      ),
    ),
    level: LevelController(autoStart: false),
    altimeter: AltimeterController(autoStart: false),
    decibel: DecibelController(autoStart: false),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Unit checks', () {
    test('Compass shortest-path delta avoids 359 -> 0 rewind', () {
      expect(CompassController.shortestDelta(359, 0), closeTo(1.0, 0.001));
      expect(CompassController.shortestDelta(0, 359), closeTo(-1.0, 0.001));
      expect(CompassController.shortestDelta(350, 10), closeTo(20.0, 0.001));
      expect(CompassController.shortestDelta(10, 350), closeTo(-20.0, 0.001));
    });

    test('ThemeController cycles System -> Light -> Dark and persists', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final controller = ThemeController();
      expect(controller.themeMode, ThemeMode.system);

      await controller.cycle();
      expect(controller.themeMode, ThemeMode.light);

      await controller.cycle();
      expect(controller.themeMode, ThemeMode.dark);

      final reloaded = ThemeController();
      await reloaded.load();
      expect(reloaded.themeMode, ThemeMode.dark);

      await reloaded.cycle();
      expect(reloaded.themeMode, ThemeMode.system);
    });

    test('Altimeter QNH calibration fixes high-pressure negative altitude offset', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      // Reproduces S25 Ultra reading ~1022 hPa on a high-pressure day at 35 m elevation.
      final rawAltitude = AltimeterController.pressureToAltitude(
        1022.0,
        AltimeterController.standardSeaLevelHpa,
      );
      expect(rawAltitude, closeTo(-72.5, 0.5));

      final qnh = AltimeterController.seaLevelFromKnownAltitude(1022.0, 35.0);
      expect(qnh, closeTo(1026.25, 0.1));
      expect(
        AltimeterController.pressureToAltitude(1022.0, qnh),
        closeTo(35.0, 0.05),
      );

      final controller = AltimeterController(
        autoStart: false,
        initialReading: AltimeterReading(
          altitudeM: rawAltitude,
          pressureHpa: 1022.0,
          gpsAltitudeM: 35.0,
          gpsIsMsl: true,
          seaLevelPressureHpa: AltimeterController.standardSeaLevelHpa,
          deltaLastMinuteM: 0.0,
          history: const <AltitudeSample>[
            AltitudeSample(timestampMs: 0, altitudeM: -72.5, pressureHpa: 1022.0),
            AltitudeSample(timestampMs: 60000, altitudeM: -72.5, pressureHpa: 1022.0),
          ],
          source: AltimeterSource.hardwareBarometer,
          calibrationSource: CalibrationSource.standard,
          hardwareSensorName: 'Barometer',
          isCalibrating: false,
        ),
      );
      addTearDown(controller.dispose);

      await controller.calibrateWithKnownAltitude(35.0);
      expect(controller.reading.value.altitudeM, closeTo(35.0, 0.1));
      expect(controller.reading.value.isCalibrated, isTrue);
      expect(controller.reading.value.deltaLastMinuteM, closeTo(0.0, 0.1));
    });
  });

  group('Layout & accessibility verification matrix', () {
    const sizes = <(String, Size)>[
      ('small 360x640', Size(360, 640)),
      ('large 430x932', Size(430, 932)),
    ];
    const modes = <(String, ThemeMode)>[
      ('light', ThemeMode.light),
      ('dark', ThemeMode.dark),
    ];
    const scales = <double>[1.0, 1.3];
    const tabs = <String>['Pusula', 'Su terazisi', 'Rakım', 'Desibel'];

    for (final (sizeName, size) in sizes) {
      for (final (modeName, mode) in modes) {
        for (final scale in scales) {
          testWidgets(
            'All 4 screens render cleanly ($sizeName, $modeName, textScale=$scale)',
            (tester) async {
              SharedPreferences.setMockInitialValues(<String, Object>{});
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1.0;
              addTearDown(() {
                tester.view.resetPhysicalSize();
                tester.view.resetDevicePixelRatio();
              });

              final themeController = ThemeController(initialMode: mode);
              final bundle = _createDeterministicBundle();
              addTearDown(() {
                themeController.dispose();
                bundle.dispose();
              });

              await tester.pumpWidget(
                MediaQuery(
                  data: MediaQueryData(
                    size: size,
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: SensorApp(
                    themeController: themeController,
                    sensors: bundle,
                  ),
                ),
              );
              await tester.pumpAndSettle(const Duration(milliseconds: 500));

              for (final tabLabel in tabs) {
                await tester.tap(find.text(tabLabel));
                await tester.pumpAndSettle(const Duration(milliseconds: 500));
                expect(tester.takeException(), isNull);

                // Ensure no visible Text widget drops below the 12 sp minimum.
                for (final widget in tester.widgetList<Text>(find.byType(Text))) {
                  final fontSize = widget.style?.fontSize;
                  if (fontSize != null) {
                    expect(
                      fontSize,
                      greaterThanOrEqualTo(AppText.minFontSize),
                      reason: 'Text "${widget.data}" fell below 12 sp',
                    );
                  }
                }
              }
            },
          );
        }
      }
    }

    testWidgets('Respects disableAnimations without errors', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final themeController = ThemeController(initialMode: ThemeMode.light);
      final bundle = _createDeterministicBundle();
      addTearDown(() {
        themeController.dispose();
        bundle.dispose();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            disableAnimations: true,
          ),
          child: SensorApp(
            themeController: themeController,
            sensors: bundle,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('theme_toggle_button')));
      await tester.pump();
      expect(themeController.themeMode, ThemeMode.dark);
      expect(tester.takeException(), isNull);
    });
  });
}
