import 'dart:math' as math;
import 'dart:ui';

import '../components/running_character.dart';
import '../track/track_section.dart';
import 'difficulty_system.dart';

typedef TrackContact<T> = ({T object, double enter, double exit});

class CollisionSystem {
  const CollisionSystem(this._difficulty);

  final DifficultySystem _difficulty;

  List<TrackContact<T>> sweep<T>({
    required Runner runner,
    required Iterable<T> objects,
    required Rect Function(T) hitbox,
    required double start,
    required double end,
  }) {
    final contacts = <TrackContact<T>>[];
    final startDistance = _difficulty.distanceAt(start);
    final endDistance = _difficulty.distanceAt(end);
    final endLane = runner.laneAfter(end - start);
    final minLane = math.min(runner.lane, endLane);
    final maxLane = math.max(runner.lane, endLane);
    for (final object in objects) {
      final box = hitbox(object);
      final near = box.top - runnerHalfLength;
      final far = box.bottom + runnerHalfLength;
      final left = box.left - runnerHalfWidth;
      final right = box.right + runnerHalfWidth;
      if (endDistance < near ||
          startDistance > far ||
          maxLane < left ||
          minLane > right) {
        continue;
      }

      var enter = startDistance >= near
          ? start
          : _difficulty.timeAtDistance(near);
      var exit = endDistance <= far ? end : _difficulty.timeAtDistance(far);
      // Lateral motion is linear until the target is reached. An endpoint
      // inside the hitbox stays in contact even if the runner has stopped.
      if (runner.lane < left || runner.lane > right) {
        final edge = runner.lane < left ? left : right;
        enter = math.max(
          enter,
          start + (edge - runner.lane).abs() * runner.laneChangeSeconds,
        );
      }
      if (endLane < left || endLane > right) {
        final edge = endLane < left ? left : right;
        exit = math.min(
          exit,
          start + (edge - runner.lane).abs() * runner.laneChangeSeconds,
        );
      }
      if (enter <= exit) {
        contacts.add((object: object, enter: enter, exit: exit));
      }
    }
    return contacts..sort((a, b) => a.enter.compareTo(b.enter));
  }
}
