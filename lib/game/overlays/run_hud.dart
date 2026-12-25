import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';
import '../../models/game_configuration.dart';
import '../../models/run_state.dart';

class RunHud extends StatelessWidget {
  const RunHud({super.key, required this.display, required this.onPause});

  final ValueListenable<RunDisplay> display;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.all(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ValueListenableBuilder<RunDisplay>(
        valueListenable: display,
        builder: (context, run, child) => Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text('امتیاز: ${persianDigits(run.score)}'),
            Text('جان: ${persianDigits(run.remainingLives)}'),
            Text('سکه: ${persianDigits(run.collectedCoins)}'),
            if (run.shieldActive) const Text('سپر فعال'),
            if (run.magnetRemaining > 0)
              Text(
                'آهنربا: ${persianDigits(run.magnetRemaining.ceil())} ثانیه',
              ),
            if (run.pickupFeedback case final feedback?)
              Text(switch (feedback) {
                PickupFeedback.shieldActivated => 'سپر دریافت شد',
                PickupFeedback.shieldConsumed => 'سپر برخورد را دفع کرد',
                PickupFeedback.magnetActivated => 'آهنربا فعال شد',
                PickupFeedback.coins => 'سکه دریافت شد',
              }),
            child!,
            for (final entry in run.missionProgress)
              Text(
                '${switch (entry.mission.objective) {
                  MissionObjective.books => 'کتاب',
                  MissionObjective.survival => 'زمان (ثانیه)',
                  MissionObjective.distance => 'مسافت (متر)',
                  MissionObjective.coins => 'سکهٔ آیتم',
                  MissionObjective.powerUps => 'فعال‌سازی قدرت ویژه',
                }}: ${persianDigits(entry.progress)} از ${persianDigits(entry.mission.target)}'
                '${entry.progress >= entry.mission.target ? ' ✓' : ''}',
              ),
          ],
        ),
        child: IconButton(
          tooltip: 'توقف',
          onPressed: onPause,
          icon: const Icon(Icons.pause),
        ),
      ),
    ),
  );
}
