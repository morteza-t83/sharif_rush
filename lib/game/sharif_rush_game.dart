import 'dart:collection';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../models/game_configuration.dart';
import '../models/run_state.dart';
import 'components/campus_course.dart';
import 'components/collectible.dart';
import 'components/obstacle.dart';
import 'components/running_character.dart';
import 'systems/collision_system.dart';
import 'systems/difficulty_system.dart';
import 'systems/health_system.dart';
import 'systems/mission_system.dart';
import 'systems/power_up_system.dart';
import 'systems/spawn_system.dart';
import 'track/track_projection.dart';
import 'track/track_section.dart';

enum RunPhase { playing, paused, gameOver }

typedef _PlannedPickupGroup = ({
  double activationTime,
  double obstacleHorizon,
  List<Collectible> items,
});

class SharifRushGame extends FlameGame {
  SharifRushGame(
    GameConfiguration configuration, {
    Random? random,
    Random? collectibleRandom,
    Random? missionRandom,
  }) : _collectibleImages = configuration.collectibleImages,
       _tuning = configuration.gameplay,
       _difficulty = DifficultySystem(configuration.gameplay),
       _run = RunState(
         remainingLives: configuration.gameplay.initialLives,
         coinScoreMultiplier: configuration.gameplay.coinScoreMultiplier,
       ) {
    _runner = Runner(
      projection: _projection,
      laneChangeSeconds: _tuning.laneChangeSeconds,
      appearance: configuration.freeCharacter(CharacterRole.runner),
    );
    _chaser = RunningCharacter(
      projection: _projection,
      appearance: configuration.freeCharacter(CharacterRole.chaser),
      depth: -7,
      priority: 1,
    );
    _missions = MissionSystem(
      _run,
      configuration.missions,
      missionRandom ?? Random(),
    );
    _spawn = SpawnSystem(
      _difficulty,
      random ?? Random(),
      collectibleRandom ?? Random(),
      configuration.collectibles,
    );
    _extendTrack(0);
  }

  ValueChanged<RunSound>? onSound;

  static const _collectionFlashSeconds = .3;
  final RunState _run;
  final Map<String, Image> _collectibleImages;
  final GameplayTuning _tuning;
  final DifficultySystem _difficulty;
  late final SpawnSystem _spawn;
  late final MissionSystem _missions;
  late final _collision = CollisionSystem(_difficulty);
  late final _health = HealthSystem(_run, _tuning.invulnerabilitySeconds);
  late final _powerUps = PowerUpSystem(_run, _difficulty);
  final _attracted = <Collectible, double>{};
  PickupFeedback? _pickupFeedback;
  double _feedbackUntil = 0;
  final _sections = <TrackSection>[];
  final _obstacles = <Obstacle>[];
  final _scenerySections = Queue<(TrackSection, List<Obstacle>)>();
  final _collectibles = <Collectible>[];
  final _plannedPickupGroups = Queue<_PlannedPickupGroup>();
  final _trackObjects = Component();

  int _trackPriority(double depth) => -(depth * 1000).round();
  double _collectionFlashUntil = 0;
  final _projection = TrackProjection();
  late final _course = CampusCourse(
    _projection,
    _visibleSections(),
    _visibleCollectibles(),
  );
  late final Runner _runner;
  late final RunningCharacter _chaser;
  late final _display = ValueNotifier<RunDisplay>(_runDisplay);
  final _phase = ValueNotifier(RunPhase.playing);
  RunResult? _finalResult;

  RunDisplay get _runDisplay => (
    score: _run.score,
    remainingLives: _run.remainingLives,
    collectedCoins: _run.collectedCoins,
    missionProgress: _run.missionProgress,
    missionRewardCoins: _missions.rewardCoins,
    shieldActive: _run.shieldActive,
    magnetRemaining: _run.magnetRemaining,
    pickupFeedback: _run.elapsedTime < _feedbackUntil ? _pickupFeedback : null,
  );

  int get initialLives => _tuning.initialLives;
  ValueListenable<RunDisplay> get display => _display;
  ValueListenable<RunPhase> get phase => _phase;
  CharacterDefinition get runnerAppearance => _runner.appearance;
  CharacterDefinition get chaserAppearance => _chaser.appearance;
  double get chaserGap => -_chaser.depth;
  double get runnerLane => _runner.lane;
  double get distance => _run.distance;
  double get elapsedTime => _run.elapsedTime;
  double get invulnerabilityRemaining => _run.invulnerabilityRemaining;
  double get forwardSpeed => _difficulty.speedAt(_run.elapsedTime);
  int get previewObstacleRows => _scenerySections.length;
  Iterable<CollectiblePlacement> get previewCollectibles => _plannedPickupGroups
      .expand((group) => group.items.map((item) => item.placement));
  bool get isGameOver => _run.remainingLives == 0;
  List<TrackSection> get trackSections => List.unmodifiable(_sections);
  List<CollectiblePlacement> get collectibles =>
      List.unmodifiable(_collectibles.map((item) => item.placement));
  TrackPoint projectTrackPoint(double lane, double depth) =>
      _projection.project(lane, depth);

  void setCharacterAppearances(
    CharacterDefinition runner,
    CharacterDefinition chaser,
  ) {
    assert(
      runner.role == CharacterRole.runner &&
          chaser.role == CharacterRole.chaser,
    );
    _runner.appearance = runner;
    _chaser.appearance = chaser;
  }

  void swipeLeft() {
    if (!paused) _runner.steer(-1);
  }

  void swipeRight() {
    if (!paused) _runner.steer(1);
  }

  void togglePause() {
    if (_phase.value == RunPhase.paused) {
      resumeRun();
    } else {
      pauseRun();
    }
  }

  void pauseRun() {
    if (_phase.value != RunPhase.playing || _finalResult != null) return;
    pauseEngine();
    _phase.value = RunPhase.paused;
  }

  void resumeRun() {
    if (_phase.value != RunPhase.paused || _finalResult != null) return;
    super.resumeEngine();
    _phase.value = RunPhase.playing;
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    // Pause before Flame handles the lifecycle event so it does not mark the
    // pause for automatic resume when the app returns to the foreground.
    if (state != AppLifecycleState.resumed) pauseRun();
    super.lifecycleStateChange(state);
  }

  @override
  void resumeEngine() {
    if (_phase.value == RunPhase.playing &&
        !isGameOver &&
        _finalResult == null) {
      super.resumeEngine();
    }
  }

  RunResult finishRun() {
    pauseEngine();
    _powerUps.clear();
    _display.value = _runDisplay;
    return _finalResult ??= RunResult(
      score: _run.score,
      distance: _run.distance,
      collectedCoins: _run.collectedCoins,
      missionRewardCoins: _missions.rewardCoins,
    );
  }

  @override
  Future<void> onLoad() async {
    _extendObstacleView(_run.distance + TrackProjection.farDepth);
    _preparePickupView();
    await addAll([_course, _trackObjects, _runner, _chaser]);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _projection.viewport = size.toSize();
  }

  @override
  void update(double dt) {
    if (paused || isGameOver) return;
    final frameStart = _run.elapsedTime;
    final frameEnd = frameStart + dt;
    while (_run.elapsedTime < frameEnd && !isGameOver) {
      final start = _run.elapsedTime;
      // Bound the lookahead even if a single frame spans much of the run.
      final pickupTime =
          _plannedPickupGroups.firstOrNull?.activationTime ??
          _spawn.nextCollectibleTime;
      final end = min(min(frameEnd, start + 1), pickupTime);
      _run.elapsedTime = _resolveContacts(start, end);
      _health.advanceTo(_run.elapsedTime);
      _powerUps.advanceTo(_run.elapsedTime);
      if (isGameOver) _powerUps.clear();
      _run.distance = _difficulty.distanceAt(_run.elapsedTime);
      _missions.update();
      _runner.advanceLaterally(_run.elapsedTime - start);
      _removePassedTrack();
      if (!isGameOver) {
        _extendTrack(_run.elapsedTime);
        if (end == pickupTime) _activatePickupGroup();
      }
    }
    final health = _tuning.initialLives == 1
        ? 1.0
        : (_run.remainingLives - 1) / (_tuning.initialLives - 1);
    _chaser.depth = isGameOver ? -1.2 : -4 - health * 3;
    _chaser.lane = _runner.lane * .72;
    _runner.shieldActive = _run.shieldActive;
    _runner.magnetActive = _run.magnetRemaining > 0;
    _course
      ..distance = _run.distance
      ..time = _run.elapsedTime;
    if (isLoaded && !isGameOver) {
      _extendObstacleView(_run.distance + TrackProjection.farDepth);
      _preparePickupView();
    }
    _attracted.removeWhere((item, start) {
      final progress = (_run.elapsedTime - start) / _collectionFlashSeconds;
      if (progress >= 1) {
        item.removeFromParent();
        return true;
      }
      item.attractionProgress = progress;
      item.targetLane = _runner.lane;
      item.priority = _trackPriority(_run.distance + item.depth);
      return false;
    });
    _runner.collectionFlash =
        max(0, _collectionFlashUntil - _run.elapsedTime) /
        _collectionFlashSeconds;
    _runner.blinkHidden =
        !isGameOver &&
        invulnerabilityRemaining > 0 &&
        ((_tuning.invulnerabilitySeconds - invulnerabilityRemaining) * 10)
            .floor()
            .isEven;
    super.update(_run.elapsedTime - frameStart);
    if (isGameOver) pauseEngine();
    _display.value = _runDisplay;
    if (isGameOver) _phase.value = RunPhase.gameOver;
  }

  double _resolveContacts(double start, double end) {
    final obstacles = _collision.sweep(
      runner: _runner,
      objects: _obstacles,
      hitbox: (obstacle) => obstacle.placement.hitbox,
      start: start,
      end: end,
    );
    final pickups = _collision.sweep(
      runner: _runner,
      objects: _collectibles,
      hitbox: (item) => item.placement.hitbox,
      start: start,
      end: end,
    );
    var nextPickup = 0;
    var cursor = start;
    void attractThrough(double time) {
      if (!_powerUps.isMagnetActiveAt(cursor)) {
        cursor = time;
        return;
      }
      for (final item in _collectibles.toList()) {
        if (item.coinValue <= 0) continue;
        final arrival = _powerUps.attractionTime(
          item.placement.hitbox.center.dy,
          cursor,
          time,
        );
        if (arrival != null) _collect(item, arrival, attracted: true);
      }
      cursor = time;
    }

    void collectThrough(double time) {
      while (nextPickup < pickups.length && pickups[nextPickup].enter <= time) {
        final pickup = pickups[nextPickup++];
        attractThrough(pickup.enter);
        _collect(pickup.object, pickup.enter);
      }
      attractThrough(time);
    }

    for (final obstacle in obstacles) {
      final damageTime = _health.damageTime(obstacle);
      if (damageTime == null) continue;
      // An overlap can become damaging when invulnerability expires.
      // Merge pickups against the actual damage time and include exact ties.
      collectThrough(damageTime);
      final shielded = _powerUps.consumeShield();
      _health.applyImpact(obstacle.object, damageTime, shielded: shielded);
      if (shielded) {
        _showFeedback(PickupFeedback.shieldConsumed, damageTime);
        onSound?.call(RunSound.powerUp);
      } else {
        onSound?.call(RunSound.damage);
      }
      if (isGameOver) return damageTime;
    }
    collectThrough(end);
    return end;
  }

  void _collect(Collectible item, double time, {bool attracted = false}) {
    if (!_collectibles.remove(item)) return;
    if (attracted) {
      _attracted[item] = time;
      item.attractionOrigin = _difficulty.distanceAt(time);
    } else {
      item.removeFromParent();
    }
    final kind = item.placement.powerUp;
    if (kind == null) {
      _run.collectedCoins += item.coinValue;
      onSound?.call(RunSound.collection);
      if (item.placement.definition?.id == 'book') _run.collectedBooks++;
      _collectionFlashUntil = max(
        _collectionFlashUntil,
        time + _collectionFlashSeconds,
      );
      if (_feedbackUntil <= time) _showFeedback(PickupFeedback.coins, time);
      return;
    }
    _powerUps.activate(kind, time);
    onSound?.call(RunSound.powerUp);
    _run.powerUpActivations++;
    _showFeedback(switch (kind) {
      PowerUpKind.shield => PickupFeedback.shieldActivated,
      PowerUpKind.magnet => PickupFeedback.magnetActivated,
    }, time);
  }

  void _showFeedback(PickupFeedback feedback, double time) {
    _pickupFeedback = feedback;
    _feedbackUntil = time + 1;
  }

  void _activatePickupGroup() {
    final group = _plannedPickupGroups.isEmpty
        ? _planPickupGroup()
        : _plannedPickupGroups.removeFirst();
    _extendTrackTo(group.obstacleHorizon);
    _collectibles.addAll(group.items);
  }

  void _preparePickupView() {
    // Allow time for Flame to mount children before they reach the fade.
    final horizon =
        _difficulty.distanceAt(_run.elapsedTime + 1) + TrackProjection.farDepth;
    while (_difficulty.distanceAt(
          _spawn.nextCollectibleTime + _tuning.collectibleLeadSeconds,
        ) <=
        horizon) {
      _plannedPickupGroups.add(_planPickupGroup());
    }
  }

  _PlannedPickupGroup _planPickupGroup() {
    final activationTime = _spawn.nextCollectibleTime;
    final passedAtActivation =
        _difficulty.distanceAt(activationTime) + TrackProjection.nearDepth;
    var obstacleHorizon = 0.0;
    final placements = _spawn.nextCollectibleGroup((horizon) {
      obstacleHorizon = max(obstacleHorizon, horizon);
      _extendObstacleView(horizon);
      // Match the sections that will still exist on the gameplay clock.
      return _visibleSections().where(
        (section) => section.end >= passedAtActivation,
      );
    });
    final items = [
      for (final placement in placements)
        Collectible(
          placement,
          _projection,
          () => _run.distance,
          image: _collectibleImages[placement.definition?.sprite],
          priority: _trackPriority(placement.hitbox.center.dy),
        ),
    ];
    _trackObjects.addAll(items);
    return (
      activationTime: activationTime,
      obstacleHorizon: obstacleHorizon,
      items: items,
    );
  }

  Iterable<CollectiblePlacement> _visibleCollectibles() sync* {
    yield* _collectibles.map((item) => item.placement);
    yield* previewCollectibles;
  }

  void _extendTrack(double elapsedTime) =>
      _extendTrackTo(_difficulty.distanceAt(elapsedTime + 3));

  Iterable<TrackSection> _extendTrackTo(double horizon) {
    while (_sections.isEmpty || _sections.last.end < horizon) {
      final (section, obstacles) = _scenerySections.isNotEmpty
          ? _scenerySections.removeFirst()
          : _makeVisibleSection();
      _sections.add(section);
      _obstacles.addAll(obstacles);
    }
    return _sections;
  }

  // Preplanned rows draw early, but only promoted rows participate in collisions.
  void _extendObstacleView(double horizon) {
    while ((_scenerySections.lastOrNull?.$1.end ?? _sections.last.end) <
        horizon) {
      _scenerySections.add(_makeVisibleSection());
    }
  }

  Iterable<TrackSection> _visibleSections() sync* {
    yield* _sections;
    for (final (section, _) in _scenerySections) {
      yield section;
    }
  }

  (TrackSection, List<Obstacle>) _makeVisibleSection() {
    final section = _spawn.nextSection();
    final obstacles = [
      for (final placement in section.obstacles)
        Obstacle(
          placement,
          _projection,
          () => _run.distance,
          priority: _trackPriority(placement.hitbox.center.dy),
        ),
    ];
    _trackObjects.addAll(obstacles);
    return (section, obstacles);
  }

  void _removePassedTrack() {
    final cutoff = _run.distance + TrackProjection.nearDepth;
    _sections.removeWhere((section) => section.end < cutoff);
    _obstacles.removeWhere((obstacle) {
      if (obstacle.placement.hitbox.bottom >= cutoff) return false;
      obstacle.removeFromParent();
      return true;
    });
    _collectibles.removeWhere((item) {
      if (item.placement.hitbox.bottom >= cutoff) return false;
      item.removeFromParent();
      return true;
    });
  }

  @override
  void onDispose() {
    _display.dispose();
    _phase.dispose();
    super.onDispose();
  }
}
