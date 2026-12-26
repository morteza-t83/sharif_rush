import 'dart:math';
import 'dart:ui';

import '../track/track_section.dart';
import 'difficulty_system.dart';

class ObstacleSectionGenerator {
  ObstacleSectionGenerator(this._difficulty, this._random);

  static const _openingSectionLength = 4.0;
  static const _lanes = [-1, 0, 1];
  static const _openingKinds = [
    ObstacleKind.trafficCone,
    ObstacleKind.recyclingBin,
    ObstacleKind.deliveryCrate,
  ];
  final DifficultySystem _difficulty;
  final Random _random;
  double _previousSectionEnd = -runnerHalfLength;
  double _previousRowContactTime = 0;
  int _previousSafeLane = 0;
  List<int> _previousOpenLanes = const [0];

  TrackSection next() {
    final tuning = _difficulty.tuning;
    final progress =
        ((_previousRowContactTime - tuning.obstacleProgressionStartSeconds) /
                (tuning.obstacleProgressionEndSeconds -
                    tuning.obstacleProgressionStartSeconds))
            .clamp(0.0, 1.0);
    final safeLane = _random.nextInt(3) - 1;
    final spacingRoll = _random.nextDouble();
    final availableObstacleLanes = [..._lanes]..remove(safeLane);
    availableObstacleLanes.shuffle(_random);
    final obstacleCount = 1 + _random.nextInt(availableObstacleLanes.length);
    final blockedLanes = availableObstacleLanes.take(obstacleCount).toList();
    final openLanes = _lanes
        .where((lane) => !blockedLanes.contains(lane))
        .toList();
    final clearTime = _difficulty.timeAtDistance(
      _previousSectionEnd + runnerHalfLength,
    );
    final reservedLaneTravel = (safeLane - _previousSafeLane).abs();
    final double start;
    if (progress == 0) {
      final extraGap =
          tuning.obstacleMinExtraGapSeconds +
          spacingRoll *
              (tuning.obstacleMaxExtraGapSeconds -
                  tuning.obstacleMinExtraGapSeconds);
      start =
          _difficulty.distanceAt(
            clearTime +
                tuning.reactionSeconds +
                reservedLaneTravel * tuning.laneChangeSeconds +
                extraGap,
          ) +
          runnerHalfLength;
    } else {
      var guaranteedLaneTravel = reservedLaneTravel;
      for (final previousOpenLane in _previousOpenLanes) {
        final nearestExit = openLanes
            .map((lane) => (lane - previousOpenLane).abs())
            .reduce(min);
        guaranteedLaneTravel = max(guaranteedLaneTravel, nearestExit);
      }
      final safeContact =
          clearTime +
          tuning.reactionSeconds +
          guaranteedLaneTravel * tuning.laneChangeSeconds +
          tuning.obstacleMinExtraGapSeconds;
      final targetInterval =
          lerpDouble(
            tuning.obstacleStartingCadenceSeconds,
            tuning.obstacleLateCadenceSeconds,
            progress,
          )! +
          (2 * spacingRoll - 1) * tuning.obstacleCadenceJitterSeconds;
      final contactTime = max(
        safeContact,
        _previousRowContactTime + targetInterval,
      );
      start = _difficulty.distanceAt(contactTime) + runnerHalfLength;
    }

    final obstacles = <ObstaclePlacement>[];
    double? rowFront;
    for (final lane in blockedLanes) {
      final openingKind = _openingKinds[_random.nextInt(_openingKinds.length)];
      final rowOffsetFraction = _random.nextDouble();
      final kind =
          progress > 0 &&
              _random.nextDouble() < tuning.obstacleLateBarrierChance * progress
          ? ObstacleKind.campusBarrier
          : openingKind;
      final (width, length) = switch (kind) {
        ObstacleKind.trafficCone => (.46, .8),
        ObstacleKind.recyclingBin => (.58, 1.0),
        ObstacleKind.deliveryCrate => (.68, 1.4),
        ObstacleKind.campusBarrier => (.68, tuning.obstacleBarrierLength),
      };
      rowFront ??= progress == 0
          ? start +
                rowOffsetFraction *
                    (_openingSectionLength -
                        (obstacleCount == 1 ? length : 1.4))
          : start;
      obstacles.add((
        kind: kind,
        hitbox: Rect.fromLTWH(lane - width / 2, rowFront, width, length),
      ));
    }
    final end = progress == 0
        ? start + _openingSectionLength
        : obstacles.map((obstacle) => obstacle.hitbox.bottom).reduce(max);
    _previousSectionEnd = end;
    _previousRowContactTime = _difficulty.timeAtDistance(
      rowFront! - runnerHalfLength,
    );
    _previousSafeLane = safeLane;
    _previousOpenLanes = openLanes;
    return (
      safeLane: safeLane,
      start: start,
      end: end,
      obstacles: List.unmodifiable(obstacles),
    );
  }
}
