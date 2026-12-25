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
  Rect? _previousPickup;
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
    double? rowFront;
    for (final lane in lanes.take(count)) {
      final kind =
          ObstacleKind.values[_random.nextInt(ObstacleKind.values.length)];
      final (width, length) = switch (kind) {
        ObstacleKind.trafficCone => (.46, .8),
        ObstacleKind.recyclingBin => (.58, 1.0),
        ObstacleKind.deliveryCrate => (.68, 1.4),
      };
      final offset = _random.nextDouble();
      // A section presents one obstacle row, with room for its longest crate.
      rowFront ??=
          start + offset * (_sectionLength - (count == 1 ? length : 1.4));
      obstacles.add((
        kind: kind,
        hitbox: Rect.fromLTWH(lane - width / 2, rowFront, width, length),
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
    final groupTime = nextCollectibleTime;
    _nextCollectibleTime += _collectibleInterval();
    var front = _difficulty.distanceAt(
      groupTime + tuning.collectibleLeadSeconds,
    );
    final group = <CollectiblePlacement>[];
    for (var index = 0; index < count; index++) {
      final previous = _previousPickup;
      if (previous != null) {
        final gap = index == 0
            ? tuning.collectibleMinSpacing
            : tuning.collectibleMinSpacing +
                  _collectibleRandom.nextDouble() *
                      (tuning.collectibleMaxSpacing -
                          tuning.collectibleMinSpacing);
        front = max(front, previous.bottom + gap);
      }
      final definition = _chooseCollectible();
      final slot = _findPickupSlot(front, previous, extendTrackThrough);
      _previousPickup = slot.hitbox;
      group.add((
        definition: definition,
        powerUp: null,
        hitbox: slot.hitbox,
        trailFrom: slot.trailFrom,
      ));
    }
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
        trailFrom: group[slot].trailFrom,
      );
      _nextPowerUpTime = groupTime + tuning.powerUpCooldownSeconds;
    }
    return group;
  }

  ({Rect hitbox, double? trailFrom}) _findPickupSlot(
    double front,
    Rect? previous,
    Iterable<TrackSection> Function(double) extendTrackThrough,
  ) {
    final tuning = _difficulty.tuning;
    const tolerance = 1e-9;
    var enter = _difficulty.timeAtDistance(max(0, front - runnerHalfLength));
    while (true) {
      final start = _difficulty.distanceAt(enter) + runnerHalfLength;
      final exit = _difficulty.timeAtDistance(
        start + _collectibleLength + runnerHalfLength,
      );
      final horizon =
          _difficulty.distanceAt(
            exit + tuning.reactionSeconds + 2 * tuning.laneChangeSeconds,
          ) +
          runnerHalfLength;
      final sections = extendTrackThrough(horizon);
      final choices = <({int lane, double? trailFrom})>[];
      var nextEnter = double.infinity;
      for (final lane in [-1, 0, 1]) {
        var blockedUntil = enter;
        double? trailFrom;
        if (previous != null) {
          final clear = _difficulty.timeAtDistance(
            previous.bottom + runnerHalfLength,
          );
          final lanes = (lane - previous.center.dx.round()).abs();
          if (lanes != 0) {
            blockedUntil = max(
              blockedUntil,
              clear + lanes * tuning.laneChangeSeconds,
            );
          } else if (enter - clear < tuning.laneChangeSeconds) {
            trailFrom = previous.center.dy;
          }
        }
        for (final section in sections) {
          final rowFront = section.obstacles.first.hitbox.top;
          final rowBack = section.obstacles
              .map((obstacle) => obstacle.hitbox.bottom)
              .reduce(max);
          final rowEnter = _difficulty.timeAtDistance(
            rowFront - runnerHalfLength,
          );
          final rowExit = _difficulty.timeAtDistance(
            rowBack + runnerHalfLength,
          );
          final lanes = (lane - section.safeLane).abs();
          final change = lanes * tuning.laneChangeSeconds;
          if (lanes == 0) {
            if (enter - rowExit < tuning.laneChangeSeconds &&
                rowEnter - exit < tuning.laneChangeSeconds) {
              trailFrom ??= (rowFront + rowBack) / 2;
            }
          } else if (enter < rowExit + change - tolerance &&
              exit > rowEnter - tuning.reactionSeconds - change + tolerance) {
            blockedUntil = max(blockedUntil, rowExit + change);
          }
        }
        if (blockedUntil <= enter + tolerance) {
          choices.add((lane: lane, trailFrom: trailFrom));
        } else {
          nextEnter = min(nextEnter, blockedUntil);
        }
      }
      if (choices.isNotEmpty) {
        final choice = choices[_collectibleRandom.nextInt(choices.length)];
        return (
          hitbox: Rect.fromLTWH(
            choice.lane - _collectibleWidth / 2,
            start,
            _collectibleWidth,
            _collectibleLength,
          ),
          trailFrom: choice.trailFrom,
        );
      }
      // Advance directly to a clearance boundary if all lanes are blocked.
      enter = nextEnter;
    }
  }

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
