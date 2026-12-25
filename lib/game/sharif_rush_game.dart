import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../models/game_configuration.dart';
import '../models/run_state.dart';
import 'components/campus_course.dart';
import 'components/running_character.dart';
import 'systems/difficulty_system.dart';
import 'track/track_projection.dart';

class SharifRushGame extends FlameGame {
  SharifRushGame(GameplayTuning tuning)
    : _tuning = tuning,
      _difficulty = DifficultySystem(tuning),
      _run = RunState(
        remainingLives: tuning.initialLives,
        coinScoreMultiplier: tuning.coinScoreMultiplier,
      );

  final RunState _run;
  final GameplayTuning _tuning;
  final DifficultySystem _difficulty;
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
  double get forwardSpeed => _difficulty.speedAt(_run.elapsedTime);
  bool get manuallyPaused => _manuallyPaused;
  TrackPoint projectTrackPoint(double lane, double depth) =>
      _projection.project(lane, depth);

  void swipeLeft() {
    if (!paused) _runner.steer(-1);
  }

  void swipeRight() {
    if (!paused) _runner.steer(1);
  }

  void togglePause() {
    _manuallyPaused = !_manuallyPaused;
    if (_manuallyPaused) {
      pauseEngine();
    } else {
      resumeEngine();
    }
  }

  @override
  Future<void> onLoad() async {
    await addAll([
      _course,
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
    if (paused) return;
    _run.elapsedTime += dt;
    _run.distance = _difficulty.distanceAt(_run.elapsedTime);
    _runner.advanceLaterally(dt);
    _course.distance = _run.distance;
    super.update(dt);
    _display.value = _runDisplay;
  }

  @override
  void onDispose() {
    _display.dispose();
    super.onDispose();
  }
}
