import 'dart:math' as math;

import '../../models/run_state.dart';
import 'collision_system.dart';

class HealthSystem {
  HealthSystem(this._run, this._invulnerabilitySeconds);

  final RunState _run;
  final double _invulnerabilitySeconds;
  double _invulnerableUntil = 0;

  double resolve(List<ObstacleContact> contacts, double end) {
    for (final contact in contacts) {
      final time = math.max(contact.enter, _invulnerableUntil);
      if (time > contact.exit || contact.obstacle.hasDamagedRunner) continue;
      contact.obstacle.hasDamagedRunner = true;
      _run.remainingLives--;
      _invulnerableUntil = time + _invulnerabilitySeconds;
      if (_run.remainingLives == 0) {
        end = time;
        break;
      }
    }
    _run.invulnerabilityRemaining = math.max(0, _invulnerableUntil - end);
    return end;
  }
}
