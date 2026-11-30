import 'altimeter_controller.dart';
import 'compass_controller.dart';
import 'decibel_controller.dart';
import 'level_controller.dart';

/// Holds the four sensor controllers for the application lifecycle.
class SensorBundle {
  SensorBundle({
    CompassController? compass,
    LevelController? level,
    AltimeterController? altimeter,
    DecibelController? decibel,
    bool autoStart = true,
  })  : compass = compass ?? CompassController(autoStart: autoStart),
        level = level ?? LevelController(autoStart: autoStart),
        altimeter = altimeter ?? AltimeterController(autoStart: autoStart),
        decibel = decibel ?? DecibelController(autoStart: autoStart);

  final CompassController compass;
  final LevelController level;
  final AltimeterController altimeter;
  final DecibelController decibel;

  void dispose() {
    compass.dispose();
    level.dispose();
    altimeter.dispose();
    decibel.dispose();
  }
}
