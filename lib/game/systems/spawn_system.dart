import 'dart:math';
import 'dart:ui';

import '../../models/game_configuration.dart';
import '../track/track_section.dart';
import 'difficulty_system.dart';

class SpawnSystem {
  SpawnSystem(
    this._difficulty,
    this._random,
    this._collectibleRandom,
    this._catalog,
  );

  static const _sectionLength = 4.0;
  // Shorter than the runner's length, which is reserved between sections.
  // Each pickup slot therefore intersects at most one section.
  static const _collectibleLength = .6;
  static const _collectibleWidth = .46;
  final DifficultySystem _difficulty;
  final Random _random;
  final Random _collectibleRandom;
  final List<CollectibleDefinition> _catalog;
  late final double _largestWeight = _catalog
      .map((item) => item.spawnWeight)
      .reduce(max);
  late final double _totalWeight = _catalog.fold(
    0.0,
    (total, item) => total + item.spawnWeight / _largestWeight,
  );
  double _previousEnd = -runnerHalfLength;
  int _previousSafeLane = 0;
  double _previousCollectibleEnd = 0;
  double _nextPowerUpTime = 0;
  late double _nextCollectibleTime = _collectibleInterval();

  double get nextCollectibleTime => _nextCollectibleTime;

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

  List<CollectiblePlacement> nextCollectibleGroup(
    Iterable<TrackSection> Function(double) extendTrackThrough,
  ) {
    final tuning = _difficulty.tuning;
    final count =
        tuning.collectibleMinCount +
        _collectibleRandom.nextInt(
          tuning.collectibleMaxCount - tuning.collectibleMinCount + 1,
        );
    final start = max(
      _difficulty.distanceAt(
        nextCollectibleTime + tuning.collectibleLeadSeconds,
      ),
      _previousCollectibleEnd + tuning.collectibleMinSpacing,
    );
    final groupTime = nextCollectibleTime;
    _nextCollectibleTime += _collectibleInterval();

    final fronts = [start];
    for (var index = 1; index < count; index++) {
      fronts.add(
        fronts.last +
            _collectibleLength +
            tuning.collectibleMinSpacing +
            _collectibleRandom.nextDouble() *
                (tuning.collectibleMaxSpacing - tuning.collectibleMinSpacing),
      );
    }
    _previousCollectibleEnd = fronts.last + _collectibleLength;
    final obstacles = extendTrackThrough(_previousCollectibleEnd)
        .expand((section) => section.obstacles)
        .toList();
    final slots = [
      for (final front in fronts)
        [
          for (final lane in [-1, 0, 1])
            if (!obstacles.any(
              (obstacle) => obstacle.hitbox.overlaps(_pickupBox(lane, front)),
            ))
              lane,
        ],
    ];
    // Keep a trail in one lane when all its slots fit there. Otherwise,
    // pick among the clear lanes independently for each slot.
    final trailLanes = slots.first
        .where((lane) => slots.every((lanes) => lanes.contains(lane)))
        .toList();
    final trailLane = trailLanes.isNotEmpty && _collectibleRandom.nextBool()
        ? _chooseLane(trailLanes)
        : null;
    final group = <CollectiblePlacement>[
      for (var index = 0; index < count; index++)
        (
          definition: _chooseCollectible(),
          powerUp: null,
          hitbox: _pickupBox(
            trailLane ?? _chooseLane(slots[index]),
            fronts[index],
          ),
        ),
    ];
    if (groupTime >= _nextPowerUpTime &&
        tuning.powerUpChance > 0 &&
        _collectibleRandom.nextDouble() < tuning.powerUpChance) {
      final kind = _collectibleRandom.nextDouble() < tuning.shieldChance
          ? PowerUpKind.shield
          : PowerUpKind.magnet;
      final slot = _collectibleRandom.nextInt(group.length);
      group[slot] = (
        definition: null,
        powerUp: kind,
        hitbox: group[slot].hitbox,
      );
      _nextPowerUpTime = groupTime + tuning.powerUpCooldownSeconds;
    }
    return group;
  }

  Rect _pickupBox(int lane, double front) => Rect.fromLTWH(
    lane - _collectibleWidth / 2,
    front,
    _collectibleWidth,
    _collectibleLength,
  );

  int _chooseLane(List<int> lanes) =>
      lanes[_collectibleRandom.nextInt(lanes.length)];

  double _collectibleInterval() {
    final tuning = _difficulty.tuning;
    return tuning.collectibleMinInterval +
        _collectibleRandom.nextDouble() *
            (tuning.collectibleMaxInterval - tuning.collectibleMinInterval);
  }

  CollectibleDefinition _chooseCollectible() {
    var weight = _collectibleRandom.nextDouble() * _totalWeight;
    for (final item in _catalog) {
      weight -= item.spawnWeight / _largestWeight;
      if (weight < 0) return item;
    }
    return _catalog.last;
  }
}
