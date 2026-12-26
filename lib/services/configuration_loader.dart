import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../models/game_configuration.dart';

Future<GameConfiguration> loadConfiguration(AssetBundle bundle) async {
  Future<Object?> read(String document) async =>
      jsonDecode(await bundle.loadString('assets/config/$document.json'));

  final characters = _catalog(await read('characters'), _character);
  final collectibles = _catalog(await read('collectibles'), _collectible);
  final missions = _catalog(await read('missions'), _mission);
  final rawGameplay = await read('gameplay');
  if (rawGameplay is! Map<String, dynamic>) {
    throw const FormatException('Expected a gameplay configuration object');
  }
  final gameplay = _gameplay(rawGameplay);

  for (final role in CharacterRole.values) {
    final catalog = characters.where((character) => character.role == role);
    if (!catalog.any((character) => character.price == 0) ||
        !catalog.any((character) => character.price > 0)) {
      throw FormatException(
        'Expected free and paid characters for ${role.name}',
      );
    }
  }
  if (collectibles.length < 6 ||
      !collectibles.any((item) => item.id == 'book') ||
      missions.length < 3) {
    throw const FormatException('Incomplete collectible or mission catalog');
  }
  if (gameplay.maximumSpeed < gameplay.initialSpeed ||
      gameplay.obstacleMaxExtraGapSeconds <
          gameplay.obstacleMinExtraGapSeconds ||
      gameplay.collectibleMaxInterval < gameplay.collectibleMinInterval ||
      gameplay.collectibleMaxCount < gameplay.collectibleMinCount ||
      gameplay.collectibleMaxSpacing < gameplay.collectibleMinSpacing) {
    throw const FormatException(
      'Gameplay maximums must meet or exceed minimums',
    );
  }
  if (gameplay.obstacleProgressionEndSeconds <=
          gameplay.obstacleProgressionStartSeconds ||
      gameplay.obstacleLateCadenceSeconds >
          gameplay.obstacleStartingCadenceSeconds ||
      gameplay.obstacleCadenceJitterSeconds >=
          gameplay.obstacleLateCadenceSeconds ||
      gameplay.obstacleBarrierLength <= 1.4) {
    throw const FormatException('Invalid obstacle progression');
  }

  final pickupSprites = collectibles.map((item) => item.sprite).toSet();
  final pickupImages = <String, ui.Image>{};
  final sprites = {
    ...characters.map((character) => character.sprite),
    ...pickupSprites,
  };
  final manifest = await AssetManifest.loadFromAssetBundle(bundle);
  final bundledAssets = manifest.listAssets().toSet();
  try {
    for (final sprite in sprites) {
      if (!sprite.startsWith('assets/images/') ||
          !bundledAssets.contains(sprite)) {
        throw FormatException('Sprite is not bundled: $sprite');
      }
      final bytes = await bundle.load(sprite);
      try {
        final codec = await ui.instantiateImageCodec(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        );
        try {
          if (pickupSprites.contains(sprite)) {
            pickupImages[sprite] = (await codec.getNextFrame()).image;
          }
        } finally {
          codec.dispose();
        }
      } on Exception {
        throw FormatException('Invalid sprite image: $sprite');
      }
    }
  } catch (_) {
    for (final image in pickupImages.values) {
      image.dispose();
    }
    rethrow;
  }

  return GameConfiguration(
    characters: characters,
    collectibles: collectibles,
    missions: missions,
    gameplay: gameplay,
    collectibleImages: Map.unmodifiable(pickupImages),
  );
}

List<T> _catalog<T>(Object? raw, T Function(Map<String, dynamic>) parse) {
  if (raw is! List) throw const FormatException('Expected a catalog list');
  final ids = <String>{};
  return raw.map((entry) {
    if (entry is! Map<String, dynamic>) {
      throw const FormatException('Expected a catalog object');
    }
    final id = _text(entry, 'id');
    if (!RegExp(r'^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$').hasMatch(id) ||
        !ids.add(id)) {
      throw FormatException('Invalid or duplicate catalog ID: $id');
    }
    return parse(entry);
  }).toList();
}

String _text(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('Expected nonempty text for $key');
}

int _integer(Map<String, dynamic> json, String key, {int minimum = 1}) {
  final value = json[key];
  if (value is int && value >= minimum) return value;
  throw FormatException('Expected integer >= $minimum for $key');
}

double _number(
  Map<String, dynamic> json,
  String key, {
  bool probability = false,
  double? defaultValue,
}) {
  final value = json.containsKey(key) ? json[key] : defaultValue;
  if (value is num &&
      value.isFinite &&
      (probability ? value >= 0 && value <= 1 : value > 0)) {
    return value.toDouble();
  }
  throw FormatException('Invalid numeric value for $key');
}

T _enumValue<T extends Enum>(
  Map<String, dynamic> json,
  String key,
  List<T> values,
) {
  final name = _text(json, key);
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Unknown $key: $name');
}

CharacterDefinition _character(Map<String, dynamic> json) =>
    CharacterDefinition(
      id: _text(json, 'id'),
      role: _enumValue(json, 'role', CharacterRole.values),
      name: _text(json, 'name'),
      price: _integer(json, 'price', minimum: 0),
      sprite: _text(json, 'sprite'),
      shirtColor: _shirtColor(json),
    );

int _shirtColor(Map<String, dynamic> json) {
  final value = _text(json, 'shirtColor');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(value)) {
    throw const FormatException('Expected a six-digit RGB shirtColor');
  }
  return 0xFF000000 | int.parse(value, radix: 16);
}

CollectibleDefinition _collectible(Map<String, dynamic> json) =>
    CollectibleDefinition(
      id: _text(json, 'id'),
      name: _text(json, 'name'),
      coinValue: _integer(json, 'coinValue'),
      spawnWeight: _number(json, 'spawnWeight'),
      sprite: _text(json, 'sprite'),
    );

MissionDefinition _mission(Map<String, dynamic> json) => MissionDefinition(
  id: _text(json, 'id'),
  objective: _enumValue(json, 'objective', MissionObjective.values),
  target: _integer(json, 'target'),
  reward: _integer(json, 'reward'),
);

GameplayTuning _gameplay(Map<String, dynamic> json) => GameplayTuning(
  laneChangeSeconds: _number(json, 'laneChangeSeconds'),
  initialSpeed: _number(json, 'initialSpeed'),
  speedIncreasePerSecond: _number(json, 'speedIncreasePerSecond'),
  maximumSpeed: _number(json, 'maximumSpeed'),
  reactionSeconds: _number(json, 'reactionSeconds'),
  obstacleMinExtraGapSeconds: _number(json, 'obstacleMinExtraGapSeconds'),
  obstacleMaxExtraGapSeconds: _number(json, 'obstacleMaxExtraGapSeconds'),
  obstacleProgressionStartSeconds: _number(
    json,
    'obstacleProgressionStartSeconds',
    defaultValue: 30,
  ),
  obstacleProgressionEndSeconds: _number(
    json,
    'obstacleProgressionEndSeconds',
    defaultValue: 210,
  ),
  obstacleStartingCadenceSeconds: _number(
    json,
    'obstacleStartingCadenceSeconds',
    defaultValue: 1.7,
  ),
  obstacleLateCadenceSeconds: _number(
    json,
    'obstacleLateCadenceSeconds',
    defaultValue: 1.14,
  ),
  obstacleCadenceJitterSeconds: _number(
    json,
    'obstacleCadenceJitterSeconds',
    defaultValue: .08,
  ),
  obstacleLateBarrierChance: _number(
    json,
    'obstacleLateBarrierChance',
    probability: true,
    defaultValue: .7,
  ),
  obstacleBarrierLength: _number(
    json,
    'obstacleBarrierLength',
    defaultValue: 3.2,
  ),
  collectibleMinInterval: _number(json, 'collectibleMinInterval'),
  collectibleMaxInterval: _number(json, 'collectibleMaxInterval'),
  collectibleMinCount: _integer(json, 'collectibleMinCount'),
  collectibleMaxCount: _integer(json, 'collectibleMaxCount'),
  collectibleLeadSeconds: _number(
    json,
    'collectibleLeadSeconds',
    defaultValue: 2,
  ),
  collectibleMinSpacing: _number(
    json,
    'collectibleMinSpacing',
    defaultValue: .8,
  ),
  collectibleMaxSpacing: _number(
    json,
    'collectibleMaxSpacing',
    defaultValue: 2.2,
  ),
  initialLives: _integer(json, 'initialLives'),
  invulnerabilitySeconds: _number(json, 'invulnerabilitySeconds'),
  magnetSeconds: _number(json, 'magnetSeconds'),
  magnetReachSeconds: _number(json, 'magnetReachSeconds'),
  powerUpChance: _number(json, 'powerUpChance', probability: true),
  shieldChance: _number(json, 'shieldChance', probability: true),
  powerUpCooldownSeconds: _number(json, 'powerUpCooldownSeconds'),
  coinScoreMultiplier: _integer(json, 'coinScoreMultiplier'),
);
