import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/game/sharif_rush_game.dart';
import 'package:sharif_rush/models/game_configuration.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

import 'support/changed_bundle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GameConfiguration configuration;

  setUpAll(() async {
    configuration = await loadConfiguration(rootBundle);
  });

  test('paid appearances leave movement, damage and scoring identical', () {
    SharifRushGame createGame() => SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
      missionRandom: Random(11),
    );
    final free = createGame();
    final paid = createGame()
      ..setCharacterAppearances(
        configuration.characters.singleWhere((c) => c.id == 'runner-campus'),
        configuration.characters.singleWhere((c) => c.id == 'chaser-campus'),
      );
    addTearDown(free.onDispose);
    addTearDown(paid.onDispose);

    for (final game in [free, paid]) {
      final obstacle = game.trackSections.first.obstacles.first;
      steerTo(game, obstacle.hitbox.center.dx.round());
      game.update(timeAtDistance(obstacle.hitbox.bottom + .5));
    }
    expect(free.runnerAppearance.id, 'runner-student');
    expect(paid.runnerAppearance.id, 'runner-campus');
    expect(paid.chaserAppearance.id, 'chaser-campus');
    expect(free.display.value.remainingLives, 2);
    expect(paid.runnerLane, free.runnerLane);
    expect(paid.distance, free.distance);
    expect(paid.forwardSpeed, free.forwardSpeed);
    expect(
      paid.display.value.remainingLives,
      free.display.value.remainingLives,
    );
    expect(paid.invulnerabilityRemaining, free.invulnerabilityRemaining);
    final freeResult = free.finishRun();
    final paidResult = paid.finishRun();
    expect(paidResult.score, freeResult.score);
    expect(paidResult.collectedCoins, freeResult.collectedCoins);
    expect(paidResult.missionRewardCoins, freeResult.missionRewardCoins);
  });

  test('a large frame detects an obstacle between its endpoints', () {
    final game = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    final obstacle = game.trackSections.first.obstacles.first;
    final lane = obstacle.hitbox.center.dx;
    if (lane < 0) game.swipeLeft();
    if (lane > 0) game.swipeRight();

    final initialGap = game.chaserGap;
    final endTime = timeAtDistance(obstacle.hitbox.bottom + 0.5);
    game.update(endTime);

    expect(game.display.value.remainingLives, 2);
    expect(game.invulnerabilityRemaining, inExclusiveRange(1.0, 1.5));
    expect(game.chaserGap, lessThan(initialGap));
  });

  test('crossing the middle lane hits an obstacle during the swipe', () {
    final game = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    final section = game.trackSections.firstWhere(
      (section) =>
          section.safeLane != 0 &&
          section.obstacles.any((obstacle) => obstacle.hitbox.center.dx == 0),
    );
    final middle = section.obstacles.singleWhere(
      (o) => o.hitbox.center.dx == 0,
    );
    for (final earlier in game.trackSections.takeWhile((s) => s != section)) {
      steerTo(game, earlier.safeLane);
      final clear = timeAtDistance(earlier.end + .35) + 1e-8;
      game.update(clear - game.elapsedTime);
    }
    steerTo(game, section.safeLane);
    final startOfSwipe = timeAtDistance(middle.hitbox.top - .35) - .2;
    game.update(startOfSwipe - game.elapsedTime);
    expect(game.display.value.remainingLives, 3);

    steerTo(game, -section.safeLane);
    game.update(.4);
    expect(game.runnerLane, -section.safeLane);
    expect(game.display.value.remainingLives, 2);
  });

  test('damage is applied once and invulnerability only uses active time', () {
    final game = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    final first = game.trackSections.first.obstacles.first;
    steerTo(game, first.hitbox.center.dx.round());
    final impact = timeAtDistance(first.hitbox.top - .35);
    game.update(impact + .01);
    expect(game.display.value.remainingLives, 2);
    expect(game.invulnerabilityRemaining, closeTo(1.49, 1e-9));

    game.update(.05);
    expect(game.display.value.remainingLives, 2);
    expect(game.invulnerabilityRemaining, closeTo(1.44, 1e-9));
    game.togglePause();
    game.update(2);
    expect(game.invulnerabilityRemaining, closeTo(1.44, 1e-9));
    game.togglePause();

    game.update(1.44);
    expect(game.invulnerabilityRemaining, closeTo(0, 1e-9));
    expect(game.display.value.remainingLives, 2);
    game.update(10);
    expect(game.display.value.remainingLives, lessThan(2));
  });

  test('backgrounding freezes an active lane change until explicit resume', () {
    final game = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(.1);
    final distance = game.distance;

    game.lifecycleStateChange(AppLifecycleState.paused);
    expect(game.phase.value, RunPhase.paused);
    game.lifecycleStateChange(AppLifecycleState.resumed);
    game.resumeEngine();
    game.swipeLeft();
    game.update(5);

    expect(game.paused, isTrue);
    expect(game.elapsedTime, .1);
    expect(game.distance, distance);
    expect(game.runnerLane, .5);

    game.resumeRun();
    game.update(.1);
    expect(game.paused, isFalse);
    expect(game.elapsedTime, .2);
    expect(game.runnerLane, 1);
  });

  test('an obstacle cannot damage again after invulnerability expires during overlap', () async {
    const path = 'assets/config/gameplay.json';
    final source = await rootBundle.loadString(path);
    final config = await loadConfiguration(
      ChangedBundle(
        path,
        source.replaceFirst(
          '"invulnerabilitySeconds": 1.5',
          '"invulnerabilitySeconds": 0.04',
        ),
      ),
    );
    final game = SharifRushGame(
      config,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    final obstacle = game.trackSections.first.obstacles.first;
    steerTo(game, obstacle.hitbox.center.dx.round());

    final impact = timeAtDistance(obstacle.hitbox.top - .35);
    game.update(impact + .01);
    expect(game.display.value.remainingLives, 2);
    game.update(.06);
    expect(game.invulnerabilityRemaining, 0);
    expect(game.distance, lessThan(obstacle.hitbox.bottom + .35));
    game.update(.02);
    expect(game.display.value.remainingLives, 2);
  });

  test('fatal impact freezes the exact time, distance and display', () {
    final game = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    final replay = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    addTearDown(replay.onDispose);

    game.update(100);
    while (!replay.isGameOver && replay.elapsedTime < 100) {
      replay.update(.013);
    }
    expect(game.isGameOver, isTrue);
    expect(game.phase.value, RunPhase.gameOver);
    expect(game.paused, isTrue);
    final centerImpacts = game.trackSections
        .expand((s) => s.obstacles)
        .where((o) => o.hitbox.center.dx == 0)
        .map((o) => o.hitbox.top - .35);
    expect(
      centerImpacts.any((impact) => (game.distance - impact).abs() < 1e-9),
      isTrue,
    );
    expect(game.elapsedTime, closeTo(timeAtDistance(game.distance), 1e-9));
    expect(game.elapsedTime, closeTo(replay.elapsedTime, 1e-9));
    expect(game.display.value.remainingLives, 0);

    final result = game.display.value;
    final distance = game.distance;
    game.togglePause();
    game.resumeEngine();
    game.swipeLeft();
    game.update(5);
    expect(game.paused, isTrue);
    expect(game.distance, distance);
    expect(game.runnerLane, 0);
    expect(game.display.value, result);
  });

  test('rapid swipes replace the target and respect both lane limits', () {
    final game = SharifRushGame(configuration);
    addTearDown(game.onDispose);
    expect(game.runnerLane, 0);

    game.swipeRight();
    game.update(0.06);
    expect(game.runnerLane, closeTo(0.3, 1e-9));
    game.swipeLeft();
    expect(game.runnerLane, closeTo(0.3, 1e-9));
    game.update(0.02);
    expect(game.runnerLane, closeTo(0.2, 1e-9));
    game.swipeLeft();
    game.swipeLeft();
    game.update(0.04);
    expect(game.runnerLane, closeTo(0, 1e-9));
    game.update(0.2);
    expect(game.runnerLane, -1);

    game.swipeRight();
    game.swipeRight();
    game.swipeRight();
    expect(game.runnerLane, -1);
    game.update(0.2);
    expect(game.runnerLane, 0);
    game.update(0.2);
    expect(game.runnerLane, 1);
    game.swipeRight();
    game.update(0.2);
    expect(game.runnerLane, 1);
  });

  test('seeded safe route remains reachable through the speed cap', () {
    final game = SharifRushGame(
      configuration,
      random: Random(17),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    final initialDisplay = game.display.value;
    expect(initialDisplay.score, 0);
    expect(initialDisplay.remainingLives, 3);
    expect(initialDisplay.collectedCoins, 0);
    expect(initialDisplay.shieldActive, isFalse);
    expect(initialDisplay.magnetRemaining, 0);
    expect(initialDisplay.pickupFeedback, isNull);
    expect(game.forwardSpeed, 8);

    final first = game.trackSections.first;
    final obstacleCounts = <int>{};
    final obstacleKinds = <Object>{};
    final gapTimes = <double>{};
    var previousLane = 0;
    while (game.elapsedTime < 130) {
      final section = game.trackSections.firstWhere(
        (s) => s.end + .35 > game.distance,
      );
      final gapTime = timeAtDistance(section.start - .35) - game.elapsedTime;
      expect(
        gapTime,
        greaterThan(.6 + (section.safeLane - previousLane).abs() * .2),
      );
      gapTimes.add(gapTime);
      obstacleCounts.add(section.obstacles.length);
      for (final obstacle in section.obstacles) {
        obstacleKinds.add(obstacle.kind);
        expect(obstacle.hitbox.top, greaterThanOrEqualTo(section.start));
        expect(obstacle.hitbox.bottom, lessThanOrEqualTo(section.end + 1e-9));
        expect(obstacle.hitbox.left, greaterThan(-1.5));
        expect(obstacle.hitbox.right, lessThan(1.5));
        expect(
          obstacle.hitbox.left > section.safeLane + .24 ||
              obstacle.hitbox.right < section.safeLane - .24,
          isTrue,
        );
      }
      game.update(min(.6, 130 - game.elapsedTime));
      steerTo(game, section.safeLane);
      final clear = min(130.0, timeAtDistance(section.end + .35) + 1e-8);
      game.update(clear - game.elapsedTime);
      expect(game.display.value.remainingLives, 3);
      previousLane = section.safeLane;
    }

    expect(obstacleCounts, {1, 2});
    expect(obstacleKinds, hasLength(3));
    expect(gapTimes, hasLength(greaterThan(10)));
    expect(game.trackSections, isNot(contains(first)));
    expect(game.forwardSpeed, 20);
    expect(game.distance, closeTo(1880, 1e-9));
    expect(
      game.display.value.score,
      1880 + 2 * game.display.value.collectedCoins,
    );
  });

  test(
    'lanes converge and scale with the viewport without moving the runner',
    () {
      final game = SharifRushGame(configuration);
      addTearDown(game.onDispose);
      game.onGameResize(Vector2(320, 640));
      game.swipeRight();
      game.update(0.1);

      final near = game.projectTrackPoint(1, 0);
      final far = game.projectTrackPoint(1, 40);
      final farLeft = game.projectTrackPoint(-1, 40);
      expect(near.position.dx, greaterThan(160));
      expect(farLeft.position.dx, lessThan(160));
      expect(far.position.dx, inExclusiveRange(160, near.position.dx));
      expect(far.position.dy, lessThan(near.position.dy));
      expect(far.scale, lessThan(near.scale));

      game.onGameResize(Vector2(480, 960));
      final resized = game.projectTrackPoint(1, 0);
      expect(resized.position.dx, closeTo(near.position.dx * 1.5, 1e-9));
      expect(resized.position.dy, closeTo(near.position.dy * 1.5, 1e-9));
      expect(resized.scale, closeTo(near.scale * 1.5, 1e-9));
      expect(game.runnerLane, 0.5);
      game.update(0.1);
      expect(game.runnerLane, 1);
    },
  );
}

double timeAtDistance(double distance) => distance >= 1680
    ? 120 + (distance - 1680) / 20
    : distance / (4 + sqrt(16 + .05 * distance));

void steerTo(SharifRushGame game, int lane) {
  final steps = lane - game.runnerLane.round();
  for (var i = 0; i < steps.abs(); i++) {
    if (steps < 0) {
      game.swipeLeft();
    } else {
      game.swipeRight();
    }
  }
}
