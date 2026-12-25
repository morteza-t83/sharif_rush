import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/game/sharif_rush_game.dart';
import 'package:sharif_rush/models/game_configuration.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GameplayTuning tuning;

  setUpAll(() async {
    tuning = (await loadConfiguration(rootBundle)).gameplay;
  });

  test('rapid swipes replace the target and respect both lane limits', () {
    final game = SharifRushGame(tuning);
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

  test('advances without input and stops accelerating at 120 seconds', () {
    final game = SharifRushGame(tuning);
    addTearDown(game.onDispose);
    expect(game.display.value, (
      score: 0,
      remainingLives: 3,
      collectedCoins: 0,
    ));
    expect(game.forwardSpeed, 8);

    game.update(10);
    expect(game.forwardSpeed, 9);
    expect(game.distance, 85);
    expect(game.display.value.score, 85);
    game.update(109);
    expect(game.forwardSpeed, closeTo(19.9, 1e-9));
    game.update(1);
    expect(game.forwardSpeed, 20);
    expect(game.distance, closeTo(1680, 1e-9));
    game.update(1);
    expect(game.forwardSpeed, 20);
    expect(game.distance, closeTo(1700, 1e-9));
    game.update(10);
    expect(game.forwardSpeed, 20);
    expect(game.display.value, (
      score: 1900,
      remainingLives: 3,
      collectedCoins: 0,
    ));
  });

  test(
    'lanes converge and scale with the viewport without moving the runner',
    () {
      final game = SharifRushGame(tuning);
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
