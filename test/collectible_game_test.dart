import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/game/sharif_rush_game.dart';
import 'package:sharif_rush/game/track/track_section.dart';
import 'package:sharif_rush/models/game_configuration.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

import 'support/changed_bundle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GameConfiguration configuration;

  setUpAll(() async {
    configuration = await loadConfiguration(rootBundle);
  });

  test('an item increases run coins and score only once', () {
    final game = SharifRushGame(
      configuration,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    game.update(3);
    final item = game.collectibles.first;
    final lane = item.hitbox.center.dx.round();
    if (lane < 0) game.swipeLeft();
    if (lane > 0) game.swipeRight();
    final arrival = timeAtDistance(item.hitbox.top - .35);
    game.update(arrival - game.elapsedTime + .01);

    final coins = item.definition.coinValue;
    expect(game.display.value.collectedCoins, coins);
    expect(game.display.value.score, game.distance.floor() + 2 * coins);
    expect(game.collectibles, isNot(contains(item)));

    game.update(.02);
    expect(game.display.value.collectedCoins, coins);
  });

  test(
    'seeded groups respect active time, placement and type weights',
    () async {
      final config = await tune({'initialLives': 1000});
      final game = SharifRushGame(
        config,
        random: Random(17),
        collectibleRandom: Random(11),
      );
      addTearDown(game.onDispose);
      game.update(1);
      game.togglePause();
      game.update(4);
      expect(game.elapsedTime, 1);
      expect(game.collectibles, isEmpty);
      game.togglePause();

      final counts = <int>{};
      final lanes = <int>{};
      final gaps = <double>{};
      final seen = <CollectiblePlacement>{};
      final frequencies = <String, int>{};
      var sawTrail = false;
      var sawScattered = false;
      var previousGroupTime = 0.0;
      const step = .05;
      while (game.elapsedTime < 900) {
        game.update(step);
        final group = game.collectibles.where(seen.add).toList();
        if (group.isEmpty) continue;

        final interval = game.elapsedTime - previousGroupTime;
        expect(interval, inInclusiveRange(1.5 - step - 1e-8, 3 + step + 1e-8));
        previousGroupTime = game.elapsedTime;
        expect(group.length, inInclusiveRange(1, 4));
        counts.add(group.length);
        final obstacles = game.trackSections.expand((s) => s.obstacles);
        final groupLanes = <int>{};
        for (final item in group) {
          expect(obstacles.any((o) => o.hitbox.overlaps(item.hitbox)), isFalse);
          final lane = item.hitbox.center.dx.round();
          expect(item.hitbox.center.dx, closeTo(lane, 1e-9));
          groupLanes.add(lane);
          frequencies.update(
            item.definition.id,
            (count) => count + 1,
            ifAbsent: () => 1,
          );
        }
        lanes.addAll(groupLanes);
        if (group.length > 1) {
          sawTrail |= groupLanes.length == 1;
          sawScattered |= groupLanes.length > 1;
        }
        for (var index = 1; index < group.length; index++) {
          final gap = group[index].hitbox.top - group[index - 1].hitbox.bottom;
          expect(gap, inInclusiveRange(.8 - 1e-8, 2.2 + 1e-8));
          gaps.add(gap);
        }
      }

      expect(counts, {1, 2, 3, 4});
      expect(lanes, {-1, 0, 1});
      expect(gaps.length, greaterThan(10));
      expect(sawTrail, isTrue);
      expect(sawScattered, isTrue);
      expect(
        frequencies.keys,
        unorderedEquals(pickupCases.map((item) => item.id)),
      );
      for (final item in pickupCases) {
        expect(
          frequencies[item.id]! / seen.length,
          closeTo(item.weight / 100, .035),
        );
      }
    },
  );

  for (final item in pickupCases) {
    test('collecting ${item.id} awards ${item.coins} coins', () async {
      final game = await courseWithPickup(front: 37.75, roll: item.roll);
      addTearDown(game.onDispose);
      final placement = game.collectibles.single;
      expect(placement.definition.id, item.id);
      expect(placement.definition.spawnWeight, item.weight);
      game.swipeRight();
      game.update(4.74 - game.elapsedTime);
      expect(game.display.value.collectedCoins, item.coins);
      expect(game.display.value.score, 37 + item.coins * 2);
      expect(game.display.value.remainingLives, 1);
    });
  }

  test('a large frame counts a pickup before the fatal impact', () async {
    final game = await courseWithPickup(front: 37.75);
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(4.5 - game.elapsedTime);
    game.update(.7);
    expect(game.isGameOver, isTrue);
    expect(game.elapsedTime, closeTo(4.8, 1e-9));
    expect(game.display.value.collectedCoins, 5);
    expect(game.display.value.score, 48);
  });

  test('a pickup tied with the fatal collision gets priority', () async {
    final game = await courseWithPickup(front: 39.57);
    addTearDown(game.onDispose);
    final item = game.collectibles.single;
    // Both expanded hitboxes cover depth 39.6. Enter them laterally at
    // the same time while swiping from the clear middle lane.
    game.update(4.844 - game.elapsedTime);
    game.swipeRight();
    game.update(.5);
    expect(game.isGameOver, isTrue);
    expect(game.elapsedTime, closeTo(4.95, 1e-9));
    expect(game.display.value.collectedCoins, 5);
    expect(game.collectibles, isNot(contains(item)));
  });

  test('a pickup later in the fatal frame stays uncollected', () async {
    final game = await courseWithPickup(front: 39.57);
    addTearDown(game.onDispose);
    final item = game.collectibles.single;
    game.swipeRight();
    game.update(4.5 - game.elapsedTime);
    game.update(.7);
    expect(game.isGameOver, isTrue);
    expect(game.elapsedTime, closeTo(4.8, 1e-9));
    expect(game.display.value.collectedCoins, 0);
    expect(game.display.value.score, 38);
    expect(game.collectibles, [item]);
    game.update(2);
    expect(game.display.value.collectedCoins, 0);
  });

  test('the runner can collect during invulnerability', () async {
    final game = await courseWithPickup(front: 39.57, lives: 2);
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(4.85 - game.elapsedTime);
    expect(game.display.value.remainingLives, 1);
    expect(game.display.value.collectedCoins, 0);
    game.update(.1);
    expect(game.invulnerabilityRemaining, greaterThan(0));
    expect(game.display.value.collectedCoins, 5);
    expect(game.display.value.remainingLives, 1);
  });
}

const pickupCases = [
  (id: 'lecture-notes', coins: 5, weight: 40, roll: .20),
  (id: 'book', coins: 10, weight: 25, roll: .50),
  (id: 'coffee', coins: 15, weight: 15, roll: .70),
  (id: 'mobile-phone', coins: 20, weight: 10, roll: .85),
  (id: 'laptop', coins: 30, weight: 7, roll: .94),
  (id: 'student-id', coins: 50, weight: 3, roll: .99),
];

Future<GameConfiguration> tune(Map<String, Object> overrides) async {
  const path = 'assets/config/gameplay.json';
  final source =
      jsonDecode(await rootBundle.loadString(path)) as Map<String, dynamic>;
  return loadConfiguration(
    ChangedBundle(path, jsonEncode({...source, ...overrides})),
  );
}

Future<SharifRushGame> courseWithPickup({
  required double front,
  double roll = .2,
  int lives = 1,
}) async {
  final interval = front / 8 - 2;
  final config = await tune({
    'maximumSpeed': 8,
    'initialLives': lives,
    'obstacleMinExtraGapSeconds': 4,
    'obstacleMaxExtraGapSeconds': 4,
    'collectibleMinInterval': interval,
    'collectibleMaxInterval': interval,
    'collectibleMaxCount': 1,
  });
  // The obstacle draws place a cone between 38.75 and 39.55 meters in
  // lane 1. The item draws choose its type and the rightmost clear lane.
  final game = SharifRushGame(
    config,
    random: const FixedRandom(0),
    collectibleRandom: FixedRandom(roll, last: true),
  );
  game.update(interval);
  return game;
}

class FixedRandom implements Random {
  const FixedRandom(this.roll, {this.last = false});

  final double roll;
  final bool last;

  @override
  bool nextBool() => last;

  @override
  double nextDouble() => roll;

  @override
  int nextInt(int max) => last ? max - 1 : 0;
}

double timeAtDistance(double distance) =>
    distance / (4 + sqrt(16 + .05 * distance));
