import 'dart:ui';

import '../../models/game_configuration.dart';

enum ObstacleKind { trafficCone, recyclingBin, deliveryCrate }

// Rect x coordinates are in lane widths and y coordinates are in meters.
typedef ObstaclePlacement = ({ObstacleKind kind, Rect hitbox});

enum PowerUpKind { shield, magnet }

typedef CollectiblePlacement = ({
  CollectibleDefinition? definition,
  PowerUpKind? powerUp,
  Rect hitbox,
  double? trailFrom,
});

typedef TrackSection = ({
  int safeLane,
  double start,
  double end,
  List<ObstaclePlacement> obstacles,
});

const runnerHalfWidth = .24;
const runnerHalfLength = .35;
