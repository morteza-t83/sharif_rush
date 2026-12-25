import 'dart:math' as math;

import '../../models/game_configuration.dart';

class DifficultySystem {
  const DifficultySystem(this.tuning);

  final GameplayTuning tuning;

  double get _capTime =>
      (tuning.maximumSpeed - tuning.initialSpeed) /
      tuning.speedIncreasePerSecond;

  double speedAt(double elapsedTime) => math.min(
    tuning.initialSpeed + tuning.speedIncreasePerSecond * elapsedTime,
    tuning.maximumSpeed,
  );

  double distanceAt(double elapsedTime) {
    final acceleration = tuning.speedIncreasePerSecond;
    if (acceleration == 0) return tuning.initialSpeed * elapsedTime;

    // Integrate the speed curve across the ramp and the constant-speed portion.
    final capTime = _capTime;
    final rampTime = math.min(elapsedTime, capTime);
    final rampDistance =
        (tuning.initialSpeed + speedAt(rampTime)) * rampTime / 2;
    return rampDistance + (elapsedTime - rampTime) * tuning.maximumSpeed;
  }

  double timeAtDistance(double distance) {
    final acceleration = tuning.speedIncreasePerSecond;
    if (acceleration == 0) return distance / tuning.initialSpeed;

    final capTime = _capTime;
    final capDistance = distanceAt(capTime);
    if (distance >= capDistance) {
      return capTime + (distance - capDistance) / tuning.maximumSpeed;
    }
    final initialSpeed = tuning.initialSpeed;
    final speed = math.sqrt(
      initialSpeed * initialSpeed + 2 * acceleration * distance,
    );
    return 2 * distance / (initialSpeed + speed);
  }
}
