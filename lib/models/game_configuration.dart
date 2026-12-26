import 'dart:ui' show Image;

enum CharacterRole { runner, chaser }

enum MissionObjective { books, survival, distance, coins, powerUps }

class CharacterDefinition {
  const CharacterDefinition({
    required this.id,
    required this.role,
    required this.name,
    required this.price,
    required this.sprite,
    required this.shirtColor,
  });

  final String id;
  final CharacterRole role;
  final String name;
  final int price;
  final String sprite;
  final int shirtColor;
}

class CollectibleDefinition {
  const CollectibleDefinition({
    required this.id,
    required this.name,
    required this.coinValue,
    required this.spawnWeight,
    required this.sprite,
  });

  final String id;
  final String name;
  final int coinValue;
  final double spawnWeight;
  final String sprite;
}

class MissionDefinition {
  const MissionDefinition({
    required this.id,
    required this.objective,
    required this.target,
    required this.reward,
  });

  final String id;
  final MissionObjective objective;
  final int target;
  final int reward;
}

class GameplayTuning {
  const GameplayTuning({
    required this.laneChangeSeconds,
    required this.initialSpeed,
    required this.speedIncreasePerSecond,
    required this.maximumSpeed,
    required this.reactionSeconds,
    required this.obstacleMinExtraGapSeconds,
    required this.obstacleMaxExtraGapSeconds,
    required this.obstacleProgressionStartSeconds,
    required this.obstacleProgressionEndSeconds,
    required this.obstacleStartingCadenceSeconds,
    required this.obstacleLateCadenceSeconds,
    required this.obstacleCadenceJitterSeconds,
    required this.obstacleLateBarrierChance,
    required this.obstacleBarrierLength,
    required this.collectibleMinInterval,
    required this.collectibleMaxInterval,
    required this.collectibleMinCount,
    required this.collectibleMaxCount,
    required this.collectibleLeadSeconds,
    required this.collectibleMinSpacing,
    required this.collectibleMaxSpacing,
    required this.initialLives,
    required this.invulnerabilitySeconds,
    required this.magnetSeconds,
    required this.magnetReachSeconds,
    required this.powerUpChance,
    required this.shieldChance,
    required this.powerUpCooldownSeconds,
    required this.coinScoreMultiplier,
  });

  final double laneChangeSeconds;
  final double initialSpeed;
  final double speedIncreasePerSecond;
  final double maximumSpeed;
  final double reactionSeconds;
  final double obstacleMinExtraGapSeconds;
  final double obstacleMaxExtraGapSeconds;
  final double obstacleProgressionStartSeconds;
  final double obstacleProgressionEndSeconds;
  final double obstacleStartingCadenceSeconds;
  final double obstacleLateCadenceSeconds;
  final double obstacleCadenceJitterSeconds;
  final double obstacleLateBarrierChance;
  final double obstacleBarrierLength;
  final double collectibleMinInterval;
  final double collectibleMaxInterval;
  final int collectibleMinCount;
  final int collectibleMaxCount;
  final double collectibleLeadSeconds;
  final double collectibleMinSpacing;
  final double collectibleMaxSpacing;
  final int initialLives;
  final double invulnerabilitySeconds;
  final double magnetSeconds;
  final double magnetReachSeconds;
  final double powerUpChance;
  final double shieldChance;
  final double powerUpCooldownSeconds;
  final int coinScoreMultiplier;
}

class GameConfiguration {
  GameConfiguration({
    required Iterable<CharacterDefinition> characters,
    required Iterable<CollectibleDefinition> collectibles,
    required Iterable<MissionDefinition> missions,
    required this.gameplay,
    this.collectibleImages = const {},
  }) : characters = List.unmodifiable(characters),
       collectibles = List.unmodifiable(collectibles),
       missions = List.unmodifiable(missions);

  final List<CharacterDefinition> characters;
  final List<CollectibleDefinition> collectibles;
  final List<MissionDefinition> missions;
  final GameplayTuning gameplay;
  final Map<String, Image> collectibleImages;

  CharacterDefinition freeCharacter(CharacterRole role) =>
      characters.firstWhere(
        (character) => character.role == role && character.price == 0,
      );
}
