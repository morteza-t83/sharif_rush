class RunState {
  RunState({required this.remainingLives, required this.coinScoreMultiplier});

  final int coinScoreMultiplier;
  double elapsedTime = 0;
  double distance = 0;
  int remainingLives;
  double invulnerabilityRemaining = 0;
  int collectedCoins = 0;

  int get score => distance.floor() + collectedCoins * coinScoreMultiplier;
}

typedef RunDisplay = ({int score, int remainingLives, int collectedCoins});
