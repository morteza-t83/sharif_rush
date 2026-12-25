import 'dart:math' as math;

import '../../models/run_state.dart';
import '../components/obstacle.dart';
import 'collision_system.dart';

class HealthSystem {
  HealthSystem(this._run, this._invulnerabilitySeconds);

  final RunState _run;
  final double _invulnerabilitySeconds;
  double _invulnerableUntil = 0;

  double? damageTime(TrackContact<Obstacle> contact) {
    final time = math.max(contact.enter, _invulnerableUntil);
    return time <= contact.exit && !contact.object.hasResolvedImpact
        ? time
        : null;
  }

  void applyImpact(Obstacle obstacle, double time, {required bool shielded}) {
    obstacle.hasResolvedImpact = true;
    if (!shielded) _run.remainingLives--;
    _invulnerableUntil = time + _invulnerabilitySeconds;
  }

  void advanceTo(double time) {
    _run.invulnerabilityRemaining = math.max(0, _invulnerableUntil - time);
  }
}
