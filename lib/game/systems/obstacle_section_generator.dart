import 'dart:math';
import 'dart:ui';

import '../track/track_section.dart';
import 'difficulty_system.dart';

class ObstacleSectionGenerator {
  ObstacleSectionGenerator(this._difficulty, this._random);

  static const _sectionLength = 4.0;
  final DifficultySystem _difficulty;
  final Random _random;
  double _previousSectionEnd = -runnerHalfLength;
  int _previousSafeLane = 0;

  TrackSection next() {
    final tuning = _difficulty.tuning;
    final safeLane = _random.nextInt(3) - 1;
    final laneTravelTime =
        (safeLane - _previousSafeLane).abs() * tuning.laneChangeSeconds;
    final runnerClearTime = _difficulty.timeAtDistance(
      _previousSectionEnd + runnerHalfLength,
    );
    final extraGapTime =
        tuning.obstacleMinExtraGapSeconds +
        _random.nextDouble() *
            (tuning.obstacleMaxExtraGapSeconds -
                tuning.obstacleMinExtraGapSeconds);
    final start =
        _difficulty.distanceAt(
          runnerClearTime +
              tuning.reactionSeconds +
              laneTravelTime +
              extraGapTime,
        ) +
        runnerHalfLength;
    final end = start + _sectionLength;
    final lanes = [-1, 0, 1]..remove(safeLane);
    lanes.shuffle(_random);
    final obstacleCount = 1 + _random.nextInt(lanes.length);
    final obstacles = <ObstaclePlacement>[];
    double? rowFront;
    for (final lane in lanes.take(obstacleCount)) {
      final kind =
          ObstacleKind.values[_random.nextInt(ObstacleKind.values.length)];
      final (width, length) = switch (kind) {
        ObstacleKind.trafficCone => (.46, .8),
        ObstacleKind.recyclingBin => (.58, 1.0),
        ObstacleKind.deliveryCrate => (.68, 1.4),
      };
      final rowOffsetFraction = _random.nextDouble();
      rowFront ??=
          start +
          rowOffsetFraction *
              (_sectionLength - (obstacleCount == 1 ? length : 1.4));
      obstacles.add((
        kind: kind,
        hitbox: Rect.fromLTWH(lane - width / 2, rowFront, width, length),
      ));
    }
    _previousSectionEnd = end;
    _previousSafeLane = safeLane;
    return (
      safeLane: safeLane,
      start: start,
      end: end,
      obstacles: List.unmodifiable(obstacles),
    );
  }
}
