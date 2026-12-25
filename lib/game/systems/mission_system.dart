import 'dart:math';

import '../../models/game_configuration.dart';
import '../../models/run_state.dart';

class MissionSystem {
  MissionSystem(this._run, List<MissionDefinition> catalog, Random random) {
    final shuffled = catalog.toList()..shuffle(random);
    _run.missionProgress = List.unmodifiable(
      shuffled.take(3).map((mission) => (mission: mission, progress: 0)),
    );
  }

  final RunState _run;

  int get rewardCoins => _run.missionProgress.fold(
    0,
    (total, entry) =>
        total +
        (entry.progress >= entry.mission.target ? entry.mission.reward : 0),
  );

  void update() {
    final progress = [
      for (final entry in _run.missionProgress)
        (
          mission: entry.mission,
          progress: min(entry.mission.target, switch (entry.mission.objective) {
            MissionObjective.books => _run.collectedBooks,
            MissionObjective.survival => _run.elapsedTime.floor(),
            MissionObjective.distance => _run.distance.floor(),
            MissionObjective.coins => _run.collectedCoins,
            MissionObjective.powerUps => _run.powerUpActivations,
          }),
        ),
    ];
    if (!Iterable<int>.generate(progress.length)
        .every((index) => progress[index] == _run.missionProgress[index])) {
      _run.missionProgress = List.unmodifiable(progress);
    }
  }
}
