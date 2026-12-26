import 'game_configuration.dart';

typedef MissionProgress = ({MissionDefinition mission, int progress});

extension MissionCompletion on MissionProgress {
  bool get isComplete => progress >= mission.target;
}

enum RunSound { collection, damage, powerUp }

enum PickupFeedback { shieldActivated, shieldConsumed, magnetActivated, coins }

class RunState {
  RunState({required this.remainingLives, required this.coinScoreMultiplier});

  final int coinScoreMultiplier;
  double elapsedTime = 0;
  double distance = 0;
  int remainingLives;
  double invulnerabilityRemaining = 0;
  int collectedCoins = 0;
  int collectedBooks = 0;
  int powerUpActivations = 0;
  List<MissionProgress> missionProgress = const [];
  bool shieldActive = false;
  double magnetRemaining = 0;

  int get score => distance.floor() + collectedCoins * coinScoreMultiplier;
}

typedef RunDisplay = ({
  int score,
  int remainingLives,
  int collectedCoins,
  bool shieldActive,
  double magnetRemaining,
  PickupFeedback? pickupFeedback,
  List<MissionProgress> missionProgress,
  int missionRewardCoins,
});

/// One immutable snapshot per run. Retries reuse the same result instance.
final class RunResult {
  RunResult({
    required this.score,
    required this.distance,
    required this.collectedCoins,
    this.missionRewardCoins = 0,
  }) {
    if (score < 0 ||
        !distance.isFinite ||
        distance < 0 ||
        collectedCoins < 0 ||
        missionRewardCoins < 0) {
      throw ArgumentError('Invalid run result');
    }
  }

  final int score;
  final double distance;
  final int collectedCoins;
  final int missionRewardCoins;
}
