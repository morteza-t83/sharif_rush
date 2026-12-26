import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/game/sharif_rush_game.dart';
import 'package:sharif_rush/game/track/track_section.dart';
import 'package:sharif_rush/models/game_configuration.dart';
import 'package:sharif_rush/models/run_state.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

import 'support/changed_bundle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GameConfiguration configuration;

  setUpAll(() async {
    configuration = await loadConfiguration(rootBundle);
  });

  test('fresh runs select three distinct missions and reset progress', () {
    final selections = <String>{};
    for (var seed = 0; seed < 10; seed++) {
      final game = SharifRushGame(configuration, missionRandom: Random(seed));
      addTearDown(game.onDispose);
      final missions = game.display.value.missionProgress;
      final ids = missions.map((entry) => entry.mission.id).toSet();
      expect(ids, hasLength(3));
      selections.add((ids.toList()..sort()).join(','));
      expect(missions.map((entry) => entry.progress), everyElement(0));
      game.update(2);
      final survival = game.display.value.missionProgress.where(
        (entry) => entry.mission.objective == MissionObjective.survival,
      );
      expect(survival.map((entry) => entry.progress), everyElement(2));
    }
    expect(selections.length, greaterThan(1));
  });

  test('book, distance and survival rewards use the fatal cutoff', () async {
    final game = await courseWithPickup(
      front: 28.75,
      roll: .50,
      missions: const [
        MissionDefinition(
          id: 'books',
          objective: MissionObjective.books,
          target: 1,
          reward: 50,
        ),
        MissionDefinition(
          id: 'time',
          objective: MissionObjective.survival,
          target: 5,
          reward: 100,
        ),
        MissionDefinition(
          id: 'distance',
          objective: MissionObjective.distance,
          target: 38,
          reward: 75,
        ),
      ],
    );
    addTearDown(game.onDispose);
    final sounds = <RunSound>[];
    game.onFrameSounds = (frame, {required endsRun}) {
      expect(endsRun, isTrue);
      sounds.addAll(frame);
    };
    game.swipeRight();
    game.update(8);
    expect(game.isGameOver, isTrue);
    expect(sounds, [RunSound.collection, RunSound.damage]);
    expect(game.finishRun().missionRewardCoins, 125);
    expect(game.finishRun().score, 58);
  });

  test('activation earns a mission reward without item coins', () async {
    final game = await courseWithPickup(
      front: 38.75,
      powerUpChance: 1,
      missions: const [
        MissionDefinition(
          id: 'power',
          objective: MissionObjective.powerUps,
          target: 1,
          reward: 25,
        ),
        MissionDefinition(
          id: 'time',
          objective: MissionObjective.survival,
          target: 60,
          reward: 100,
        ),
        MissionDefinition(
          id: 'distance',
          objective: MissionObjective.distance,
          target: 500,
          reward: 75,
        ),
      ],
    );
    addTearDown(game.onDispose);
    game.update(4.71 - game.elapsedTime);
    game.swipeRight();
    game.update(.0901);
    expect(game.finishRun().missionRewardCoins, 25);
    expect(game.finishRun().collectedCoins, 0);
  });

  test('a tied shield pickup prevents damage', () async {
    final game = await courseWithPickup(front: 38.75, powerUpChance: 1);
    addTearDown(game.onDispose);
    game.update(4.71 - game.elapsedTime);
    final sounds = <RunSound>[];
    game.onFrameSounds = (frame, {required endsRun}) {
      expect(endsRun, isFalse);
      sounds.addAll(frame);
    };
    game.swipeRight();
    game.update(.0901);
    expect(game.display.value.remainingLives, 1);
    expect(sounds, [RunSound.powerUp, RunSound.powerUp]);
    expect(game.invulnerabilityRemaining, closeTo(1.4999, 1e-8));
    expect(game.display.value.collectedCoins, 0);
  });

  test('magnet reaches across lanes once and expires in active time', () async {
    final game = SharifRushGame(
      await tune({
        'maximumSpeed': 8,
        'powerUpChance': 1,
        'shieldChance': 0,
        'collectibleMinInterval': 1.5,
        'collectibleMaxInterval': 1.5,
        'collectibleMaxCount': 1,
        'obstacleMinExtraGapSeconds': 30,
        'obstacleMaxExtraGapSeconds': 30,
      }),
      random: const FixedRandom(0),
      collectibleRandom: const FixedRandom(.2, last: true),
    );
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(3.5);
    expect(game.display.value.magnetRemaining, closeTo(7.95625, 1e-8));
    game.swipeLeft();
    game.update(.7);
    expect(game.display.value.collectedCoins, 0);
    game.update(.1);
    expect(game.display.value.collectedCoins, 5);
    game.update(.4);
    expect(game.display.value.collectedCoins, 5);
    game.pauseRun();
    final remaining = game.display.value.magnetRemaining;
    game.update(20);
    expect(game.display.value.magnetRemaining, remaining);
    game.resumeRun();
    game.update(remaining);
    expect(game.display.value.magnetRemaining, 0);
    expect(game.collectibles.where((item) => item.powerUp != null), isEmpty);
    game.update(.6);
    expect(
      game.collectibles.singleWhere((item) => item.powerUp != null).powerUp,
      PowerUpKind.magnet,
    );
  });

  test('seeded power-ups use clear slots and respect spawn cooldown', () async {
    final game = SharifRushGame(
      await tune({'initialLives': 1000}),
      random: Random(17),
      collectibleRandom: Random(11),
    );
    addTearDown(game.onDispose);
    final seen = <CollectiblePlacement>{};
    final kinds = <PowerUpKind>{};
    var previous = double.negativeInfinity;
    while (game.elapsedTime < 250) {
      game.update(.05);
      final newPowerUps = game.collectibles.where(
        (item) => item.powerUp != null && seen.add(item),
      );
      for (final item in newPowerUps) {
        expect(game.elapsedTime - previous, greaterThanOrEqualTo(9.95));
        previous = game.elapsedTime;
        kinds.add(item.powerUp!);
        final obstacles = game.trackSections.expand((s) => s.obstacles);
        expect(obstacles.any((o) => o.hitbox.overlaps(item.hitbox)), isFalse);
      }
    }
    expect(kinds, PowerUpKind.values.toSet());
  });

  test('a one-slot group can consist of a single power-up', () async {
    final game = SharifRushGame(
      await tune({
        'collectibleMinInterval': 1.5,
        'collectibleMaxInterval': 1.5,
        'collectibleMinCount': 1,
        'collectibleMaxCount': 1,
        'powerUpChance': 1,
        'shieldChance': 1,
      }),
      random: Random(17),
      collectibleRandom: Random(11),
    );
    addTearDown(game.onDispose);
    game.update(1.5);
    expect(game.collectibles.single.powerUp, PowerUpKind.shield);
  });

  test(
    'a short pickup lead leaves front clearance at group activation',
    () async {
      final game = SharifRushGame(
        await tune({
          'collectibleMinInterval': 1.5,
          'collectibleMaxInterval': 1.5,
          'collectibleMinCount': 1,
          'collectibleMaxCount': 1,
          'collectibleLeadSeconds': .01,
          'powerUpChance': 0,
        }),
        random: Random(17),
        collectibleRandom: Random(11),
      );
      addTearDown(game.onDispose);
      game.update(1.5);
      expect(
        game.collectibles.single.hitbox.top,
        greaterThan(game.distance + runnerHalfLength),
      );
    },
  );

  test('magnet refreshes alongside a non-stacking shield', () async {
    final rolls = AdjustableRandom();
    final config = await tune({
      'maximumSpeed': 8,
      'powerUpChance': 1,
      'powerUpCooldownSeconds': 1,
      'collectibleMinInterval': 1.5,
      'collectibleMaxInterval': 1.5,
      'collectibleMaxCount': 1,
      'obstacleMinExtraGapSeconds': 8,
      'obstacleMaxExtraGapSeconds': 8,
    });
    final game = SharifRushGame(
      config,
      random: const FixedRandom(0),
      collectibleRandom: rolls,
    );
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(3.1);
    rolls.roll = .8;
    game.update(2);
    expect(game.display.value.shieldActive, isTrue);
    expect(game.display.value.magnetRemaining, 0);
    game.update(1.4);
    expect(game.display.value.magnetRemaining, closeTo(7.95625, 1e-8));
    game.swipeLeft();
    game.swipeLeft();
    game.update(1.5);
    expect(game.display.value.magnetRemaining, closeTo(7.95625, 1e-8));
    expect(game.display.value.shieldActive, isTrue);
    game.swipeRight();
    game.swipeRight();
    game.update(.9);
    expect(game.display.value.shieldActive, isFalse);
    expect(game.display.value.remainingLives, 3);
    expect(game.display.value.magnetRemaining, greaterThan(0));
    expect(game.display.value.collectedCoins, 0);

    final restarted = SharifRushGame(config);
    addTearDown(restarted.onDispose);
    expect(restarted.display.value.magnetRemaining, 0);
    expect(restarted.display.value.shieldActive, isFalse);
  });

  test('a shield collected while invulnerable stays available', () async {
    final game = await courseWithPickup(
      front: 39.57,
      lives: 2,
      powerUpChance: 1,
    );
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(4.81 - game.elapsedTime);
    game.swipeLeft();
    game.update(.14);
    expect(game.invulnerabilityRemaining, greaterThan(0));
    expect(game.display.value.shieldActive, isTrue);
    expect(game.display.value.remainingLives, 1);
  });

  test(
    'a second obstacle cannot consume a shield during invulnerability',
    () async {
      final game = SharifRushGame(
        await tune({
          'maximumSpeed': 8,
          'powerUpChance': 1,
          'shieldChance': 1,
          'collectibleLeadSeconds': .1,
          'collectibleMinInterval': 1.5,
          'collectibleMaxInterval': 1.5,
          'collectibleMaxCount': 1,
          'obstacleMinExtraGapSeconds': .15,
          'obstacleMaxExtraGapSeconds': .15,
        }),
        random: const FixedRandom(0),
        collectibleRandom: const FixedRandom(.2, last: true),
      );
      addTearDown(game.onDispose);
      game.swipeRight();
      game.update(1);
      expect(game.display.value.remainingLives, 2);
      game.swipeLeft();
      game.swipeLeft();
      game.update(.7);
      expect(game.display.value.shieldActive, isTrue);
      game.swipeRight();
      game.swipeRight();
      game.update(.7);
      expect(game.invulnerabilityRemaining, greaterThan(0));
      expect(game.display.value.shieldActive, isTrue);
      game.update(1.3);
      expect(game.display.value.shieldActive, isFalse);
      expect(game.display.value.remainingLives, 2);
    },
  );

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

    final coins = item.definition!.coinValue;
    expect(game.display.value.collectedCoins, coins);
    expect(game.display.value.score, game.distance.floor() + 2 * coins);
    expect(game.collectibles, isNot(contains(item)));

    game.update(.02);
    expect(game.display.value.collectedCoins, coins);
  });

  test(
    'seeded groups respect active time, placement and type weights',
    () async {
      final config = await tune({'initialLives': 1000, 'powerUpChance': 0});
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
            item.definition!.id,
            (count) => count + 1,
            ifAbsent: () => 1,
          );
        }
        lanes.addAll(groupLanes);
        if (group.length > 1) {
          sawTrail |= groupLanes.length == 1;
        }
        for (var index = 1; index < group.length; index++) {
          final gap = group[index].hitbox.top - group[index - 1].hitbox.bottom;
          expect(gap, greaterThanOrEqualTo(.8 - 1e-8));
          gaps.add(gap);
        }
      }

      expect(counts, {1, 2, 3, 4});
      expect(lanes, {-1, 0, 1});
      expect(gaps.length, greaterThan(10));
      expect(sawTrail, isTrue);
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

  test(
    'seeded rows can all be traversed from starting speed through the cap',
    () async {
      final config = await tune({'powerUpChance': 0});
      SharifRushGame seeded() => SharifRushGame(
        config,
        random: Random(17),
        collectibleRandom: Random(7),
      );
      final scout = SharifRushGame(
        await tune({'powerUpChance': 0, 'initialLives': 1000}),
        random: Random(17),
        collectibleRandom: Random(7),
      );
      final replay = seeded();
      addTearDown(scout.onDispose);
      addTearDown(replay.onDispose);

      final sections = <TrackSection>{};
      final items = <CollectiblePlacement>{};
      const horizon = 135.0;
      while (scout.elapsedTime < horizon) {
        scout.update(.05);
        sections.addAll(scout.trackSections);
        items.addAll(scout.collectibles);
      }

      final rows = <({int lane, double enter, double exit, bool obstacle})>[];
      var compactTrails = 0;
      var totalCoins = 0;
      for (final section in sections) {
        final front = section.obstacles.first.hitbox.top;
        expect(
          section.obstacles.map((item) => item.hitbox.top),
          everyElement(front),
        );
        expect(
          section.obstacles.map((item) => item.hitbox.center.dx.round()),
          isNot(contains(section.safeLane)),
        );
        final back = section.obstacles
            .map((item) => item.hitbox.bottom)
            .reduce(max);
        rows.add((
          lane: section.safeLane,
          enter: timeAtDistance(front - runnerHalfLength),
          exit: timeAtDistance(back + runnerHalfLength),
          obstacle: true,
        ));
      }
      for (final item in items) {
        final enter = timeAtDistance(item.hitbox.top - runnerHalfLength);
        final exit = timeAtDistance(item.hitbox.bottom + runnerHalfLength);
        if (exit > horizon) continue;
        if (item.trailFrom != null) compactTrails++;
        totalCoins += item.definition!.coinValue;
        rows.add((
          lane: item.hitbox.center.dx.round(),
          enter: enter,
          exit: exit,
          obstacle: false,
        ));
      }
      rows.removeWhere((row) => row.exit > horizon);
      rows.sort((a, b) => a.enter.compareTo(b.enter));
      expect(compactTrails, greaterThan(10));

      var lane = 0;
      var clear = 0.0;
      final speedsWithChanges = <String>{};
      final laneChanges = <int>{};
      for (final row in rows) {
        final delta = row.lane - lane;
        if (delta != 0) {
          final reaction = row.obstacle ? .6 : 0.0;
          expect(
            row.enter - clear + 1e-8,
            greaterThanOrEqualTo(delta.abs() * .2 + reaction),
          );
          replay.update(reaction);
          for (var swipe = 0; swipe < delta.abs(); swipe++) {
            if (delta > 0) {
              replay.swipeRight();
            } else {
              replay.swipeLeft();
            }
          }
          laneChanges.add(delta.abs());
          speedsWithChanges.add(
            row.enter < 5
                ? 'start'
                : row.enter < 120
                ? 'ramp'
                : 'cap',
          );
        }
        clear = max(clear, row.exit);
        replay.update(max(0, clear - replay.elapsedTime));
        expect(replay.runnerLane, closeTo(row.lane, 1e-8));
        expect(replay.display.value.remainingLives, 3);
        lane = row.lane;
      }
      expect(laneChanges, {1, 2});
      expect(speedsWithChanges, {'start', 'ramp', 'cap'});
      expect(replay.display.value.collectedCoins, totalCoins);
    },
  );

  for (final item in pickupCases) {
    test('collecting ${item.id} awards ${item.coins} coins', () async {
      final game = await courseWithPickup(front: 28.75, roll: item.roll);
      addTearDown(game.onDispose);
      final placement = game.collectibles.single;
      expect(placement.definition!.id, item.id);
      expect(placement.definition!.spawnWeight, item.weight);
      game.swipeRight();
      game.update(3.59 - game.elapsedTime);
      expect(game.display.value.collectedCoins, item.coins);
      expect(game.display.value.score, 28 + item.coins * 2);
      expect(game.display.value.remainingLives, 1);
    });
  }

  test('a large frame counts a pickup before the fatal impact', () async {
    final game = await courseWithPickup(front: 28.75);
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
    final game = await courseWithPickup(
      front: 38.75,
      missions: coinMissionCatalog,
    );
    addTearDown(game.onDispose);
    final item = game.collectibles.single;
    game.update(4.71 - game.elapsedTime);
    game.swipeRight();
    game.update(.5);
    expect(game.isGameOver, isTrue);
    expect(game.elapsedTime, closeTo(4.8, 1e-9));
    expect(game.finishRun().missionRewardCoins, 50);
    expect(game.display.value.collectedCoins, 5);
    expect(game.collectibles, isNot(contains(item)));
  });

  test('a pickup later in the fatal frame stays uncollected', () async {
    final game = await courseWithPickup(
      front: 39.57,
      missions: coinMissionCatalog,
    );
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
    expect(game.display.value.missionRewardCoins, 0);
    game.update(2);
    expect(game.display.value.collectedCoins, 0);
  });

  test('the runner can collect during invulnerability', () async {
    final game = await courseWithPickup(front: 39.57, lives: 2);
    addTearDown(game.onDispose);
    game.swipeRight();
    game.update(4.81 - game.elapsedTime);
    expect(game.display.value.remainingLives, 1);
    expect(game.display.value.collectedCoins, 0);
    game.swipeLeft();
    game.update(.14);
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

const coinMissionCatalog = [
  MissionDefinition(
    id: 'coins',
    objective: MissionObjective.coins,
    target: 5,
    reward: 50,
  ),
  MissionDefinition(
    id: 'time',
    objective: MissionObjective.survival,
    target: 60,
    reward: 100,
  ),
  MissionDefinition(
    id: 'distance',
    objective: MissionObjective.distance,
    target: 500,
    reward: 75,
  ),
];

Future<SharifRushGame> courseWithPickup({
  required double front,
  double roll = .2,
  int lives = 1,
  double powerUpChance = 0,
  List<MissionDefinition>? missions,
}) async {
  final interval = front / 8 - 2;
  final config = await tune({
    'maximumSpeed': 8,
    'initialLives': lives,
    'powerUpChance': powerUpChance,
    'shieldChance': 1,
    'obstacleMinExtraGapSeconds': 4.2,
    'obstacleMaxExtraGapSeconds': 4.2,
    'collectibleMinInterval': interval,
    'collectibleMaxInterval': interval,
    'collectibleMaxCount': 1,
  });
  final game = SharifRushGame(
    missions == null
        ? config
        : GameConfiguration(
            characters: config.characters,
            collectibles: config.collectibles,
            gameplay: config.gameplay,
            missions: missions,
          ),
    missionRandom: Random(0),
    random: _CenteredCrateRandom(),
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

class _CenteredCrateRandom implements Random {
  int _draw = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => max == 3 ? 1 + _draw++ % 2 : 0;
}

class AdjustableRandom implements Random {
  double roll = .2;

  @override
  double nextDouble() => roll;

  @override
  int nextInt(int max) => max - 1;

  @override
  bool nextBool() => true;
}

double timeAtDistance(double distance) => distance >= 1680
    ? 120 + (distance - 1680) / 20
    : distance / (4 + sqrt(16 + .05 * distance));
