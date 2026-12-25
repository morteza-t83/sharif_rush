import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.score,
    required this.bestScore,
    required this.collectedCoins,
    required this.missionRewardCoins,
    required this.onRestart,
    required this.onMenu,
    required this.saveNotice,
    required this.capture,
  });

  final int score;
  final int bestScore;
  final int collectedCoins;
  final int missionRewardCoins;
  final VoidCallback onRestart;
  final VoidCallback onMenu;
  final Widget saveNotice;
  final Widget capture;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black54,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                capture,
                Text(
                  'پایان بازی',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text('امتیاز نهایی: ${persianDigits(score)}'),
                Text('بهترین امتیاز: ${persianDigits(bestScore)}'),
                Text('سکه‌های جمع‌آوری‌شده: ${persianDigits(collectedCoins)}'),
                Text('پاداش مأموریت‌ها: ${persianDigits(missionRewardCoins)}'),
                saveNotice,
                FilledButton(
                  onPressed: onRestart,
                  child: const Text('شروع دوباره'),
                ),
                TextButton(
                  onPressed: onMenu,
                  child: const Text('بازگشت به منوی اصلی'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
