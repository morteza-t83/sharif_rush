import 'dart:math';

import '../../models/run_state.dart';
import '../track/track_section.dart';
import 'difficulty_system.dart';

class PowerUpSystem {
  PowerUpSystem(this._run, this._difficulty);

  final RunState _run;
  final DifficultySystem _difficulty;
  double _magnetUntil = 0;

  void activate(PowerUpKind kind, double time) {
    switch (kind) {
      case PowerUpKind.shield:
        _run.shieldActive = true;
      case PowerUpKind.magnet:
        _magnetUntil = time + _difficulty.tuning.magnetSeconds;
    }
  }

  bool consumeShield() {
    final shielded = _run.shieldActive;
    _run.shieldActive = false;
    return shielded;
  }

  void advanceTo(double time) {
    _run.magnetRemaining = max(0, _magnetUntil - time);
  }

  void clear() {
    _run.shieldActive = false;
    _magnetUntil = 0;
    _run.magnetRemaining = 0;
  }

  bool isMagnetActiveAt(double time) => time < _magnetUntil;

  double? attractionTime(double depth, double start, double end) {
    if (!isMagnetActiveAt(start) || depth < _difficulty.distanceAt(start)) {
      return null;
    }
    double reachAt(double time) =>
        _difficulty.distanceAt(time) +
        _difficulty.speedAt(time) * _difficulty.tuning.magnetReachSeconds;
    if (depth <= reachAt(start)) return start;

    var low = start;
    var high = min(end, _magnetUntil);
    if (depth > reachAt(high)) return null;
    // The forward edge grows monotonically, including across the speed cap.
    for (var i = 0; i < 40; i++) {
      final mid = (low + high) / 2;
      if (reachAt(mid) < depth) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return high < _magnetUntil ? high : null;
  }
}
