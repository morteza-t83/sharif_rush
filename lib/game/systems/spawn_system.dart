import 'dart:math';
import 'dart:ui';

import '../track/track_section.dart';
import 'difficulty_system.dart';

class SpawnSystem {
  SpawnSystem(this._difficulty, this._random);

  static const _sectionLength = 4.0;
  final DifficultySystem _difficulty;
  final Random _random;
  double _previousEnd = -runnerHalfLength;
  int _previousSafeLane = 0;

  TrackSection nextSection() {
    final tuning = _difficulty.tuning;
    final safeLane = _random.nextInt(3) - 1;
    final changeTime =
        (safeLane - _previousSafeLane).abs() * tuning.laneChangeSeconds;
    // Measure the usable gap after the runner's rear clears the old section
    // and before its front enters the next one, integrating the speed ramp.
    final clearTime = _difficulty.timeAtDistance(
      _previousEnd + runnerHalfLength,
    );
    final extraTime =
        tuning.obstacleMinExtraGapSeconds +
        _random.nextDouble() *
            (tuning.obstacleMaxExtraGapSeconds -
                tuning.obstacleMinExtraGapSeconds);
    final start =
        _difficulty.distanceAt(
          clearTime + tuning.reactionSeconds + changeTime + extraTime,
        ) +
        runnerHalfLength;
    final end = start + _sectionLength;
    final lanes = [-1, 0, 1]..remove(safeLane);
    lanes.shuffle(_random);
    final count = 1 + _random.nextInt(lanes.length);
    final obstacles = <ObstaclePlacement>[];
    for (final lane in lanes.take(count)) {
      final kind =
          ObstacleKind.values[_random.nextInt(ObstacleKind.values.length)];
      final (width, length) = switch (kind) {
        ObstacleKind.trafficCone => (.46, .8),
        ObstacleKind.recyclingBin => (.58, 1.0),
        ObstacleKind.deliveryCrate => (.68, 1.4),
      };
      final front = start + _random.nextDouble() * (_sectionLength - length);
      obstacles.add((
        kind: kind,
        hitbox: Rect.fromLTWH(lane - width / 2, front, width, length),
      ));
    }
    _previousEnd = end;
    _previousSafeLane = safeLane;
    return (
      safeLane: safeLane,
      start: start,
      end: end,
      obstacles: List.unmodifiable(obstacles),
    );
  }
}
