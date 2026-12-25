import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../models/game_configuration.dart';
import '../models/run_state.dart';
import 'components/campus_course.dart';
import 'components/obstacle.dart';
import 'components/running_character.dart';
import 'systems/collision_system.dart';
import 'systems/difficulty_system.dart';
import 'systems/health_system.dart';
import 'systems/spawn_system.dart';
import 'track/track_projection.dart';
import 'track/track_section.dart';

class SharifRushGame extends FlameGame {
  SharifRushGame(GameplayTuning tuning, {Random? random})
    : _tuning = tuning,
      _difficulty = DifficultySystem(tuning),
      _run = RunState(
        remainingLives: tuning.initialLives,
        coinScoreMultiplier: tuning.coinScoreMultiplier,
      ) {
    _spawn = SpawnSystem(_difficulty, random ?? Random());
    _extendTrack(0);
  }

  final RunState _run;
  final GameplayTuning _tuning;
  final DifficultySystem _difficulty;
  late final SpawnSystem _spawn;
  late final _collision = CollisionSystem(_difficulty);
  late final _health = HealthSystem(_run, _tuning.invulnerabilitySeconds);
  final _sections = <TrackSection>[];
  final _obstacles = <Obstacle>[];
  final _obstacleLayer = Component();
  int _obstaclePriority = 0;
  final _projection = TrackProjection();
  late final _course = CampusCourse(_projection);
  late final _runner = Runner(
    projection: _projection,
    laneChangeSeconds: _tuning.laneChangeSeconds,
  );
  late final _display = ValueNotifier<RunDisplay>(_runDisplay);
  bool _manuallyPaused = false;

  RunDisplay get _runDisplay => (
    score: _run.score,
    remainingLives: _run.remainingLives,
    collectedCoins: _run.collectedCoins,
  );

  ValueListenable<RunDisplay> get display => _display;
  double get runnerLane => _runner.lane;
  double get distance => _run.distance;
  double get elapsedTime => _run.elapsedTime;
  double get invulnerabilityRemaining => _run.invulnerabilityRemaining;
  double get forwardSpeed => _difficulty.speedAt(_run.elapsedTime);
  bool get manuallyPaused => _manuallyPaused;
  bool get isGameOver => _run.remainingLives == 0;
  List<TrackSection> get trackSections => List.unmodifiable(_sections);
  TrackPoint projectTrackPoint(double lane, double depth) =>
      _projection.project(lane, depth);

  void swipeLeft() {
    if (!paused) _runner.steer(-1);
  }

  void swipeRight() {
    if (!paused) _runner.steer(1);
  }

  void togglePause() {
    if (isGameOver) return;
    _manuallyPaused = !_manuallyPaused;
    if (_manuallyPaused) {
      pauseEngine();
    } else {
      resumeEngine();
    }
  }

  @override
  void resumeEngine() {
    if (!isGameOver) super.resumeEngine();
  }

  @override
  Future<void> onLoad() async {
    await addAll([
      _course,
      _obstacleLayer,
      _runner,
      RunningCharacter(
        projection: _projection,
        shirtColor: const Color(0xFFC77533),
        depth: -5,
        priority: 2,
      ),
    ]);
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
      final end = min(frameEnd, start + 1);
      final contacts = _collision.sweep(
        runner: _runner,
        obstacles: _obstacles,
        start: start,
        end: end,
      );
      _run.elapsedTime = _health.resolve(contacts, end);
      _run.distance = _difficulty.distanceAt(_run.elapsedTime);
      _runner.advanceLaterally(_run.elapsedTime - start);
      _removePassedTrack();
      if (!isGameOver) _extendTrack(_run.elapsedTime);
    }
    _course.distance = _run.distance;
    for (final obstacle in _obstacles) {
      obstacle.runnerDistance = _run.distance;
    }
    _runner.blinkHidden =
        !isGameOver &&
        invulnerabilityRemaining > 0 &&
        ((_tuning.invulnerabilitySeconds - invulnerabilityRemaining) * 10)
            .floor()
            .isEven;
    super.update(_run.elapsedTime - frameStart);
    if (isGameOver) pauseEngine();
    _display.value = _runDisplay;
  }

  void _extendTrack(double elapsedTime) {
    final horizon = _difficulty.distanceAt(elapsedTime + 3);
    while (_sections.isEmpty || _sections.last.end < horizon) {
      final section = _spawn.nextSection();
      _sections.add(section);
      // New sections are farther away and render behind older sections.
      for (final placement in section.obstacles) {
        final obstacle = Obstacle(
          placement,
          _projection,
          priority: _obstaclePriority--,
        );
        _obstacles.add(obstacle);
        _obstacleLayer.add(obstacle);
      }
    }
  }

  void _removePassedTrack() {
    final cutoff = _run.distance + TrackProjection.nearDepth;
    _sections.removeWhere((section) => section.end < cutoff);
    _obstacles.removeWhere((obstacle) {
      if (obstacle.placement.hitbox.bottom >= cutoff) return false;
      obstacle.removeFromParent();
      return true;
    });
  }

  @override
  void onDispose() {
    _display.dispose();
    super.onDispose();
  }
}
