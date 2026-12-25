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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.all(8),
      color: const Color(0xFFF9F1DD),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: ValueListenableBuilder<RunDisplay>(
          valueListenable: display,
          builder: (context, run, child) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DefaultTextStyle.merge(
                      style: theme.textTheme.labelLarge,
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text('امتیاز: ${persianDigits(run.score)}'),
                          Text(
                            'جان: ${persianDigits(run.remainingLives)}',
                            style: TextStyle(
                              color: run.remainingLives == 1
                                  ? theme.colorScheme.error
                                  : null,
                            ),
                          ),
                          Text('سکه: ${persianDigits(run.collectedCoins)}'),
                        ],
                      ),
                    ),
                  ),
                  child!,
                ],
              ),
              Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  for (final entry in run.missionProgress)
                    Text(
                      '${switch (entry.mission.objective) {
                        MissionObjective.books => 'کتاب',
                        MissionObjective.survival => 'زمان (ثانیه)',
                        MissionObjective.distance => 'مسافت (متر)',
                        MissionObjective.coins => 'سکهٔ آیتم',
                        MissionObjective.powerUps => 'فعال‌سازی قدرت ویژه',
                      }}: ${persianDigits(entry.progress)} از ${persianDigits(entry.mission.target)}'
                      '${entry.isComplete ? ' ✓' : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: Wrap(
                  key: ValueKey((
                    run.shieldActive,
                    run.magnetRemaining > 0,
                    run.pickupFeedback,
                  )),
                  spacing: 12,
                  children: [
                    if (run.shieldActive) const Text('سپر فعال'),
                    if (run.magnetRemaining > 0)
                      Text(
                        'آهنربا: ${persianDigits(run.magnetRemaining.ceil())} ثانیه',
                      ),
                    if (run.pickupFeedback case final feedback?)
                      Text(switch (feedback) {
                        PickupFeedback.shieldActivated => 'سپر دریافت شد',
                        PickupFeedback.shieldConsumed =>
                          'سپر برخورد را دفع کرد',
                        PickupFeedback.magnetActivated => 'آهنربا فعال شد',
                        PickupFeedback.coins => 'سکه دریافت شد',
                      }),
                  ],
                ),
              ),
            ],
          ),
          child: IconButton(
            tooltip: 'توقف',
            onPressed: onPause,
            icon: const Icon(Icons.pause_rounded),
          ),
        ),
      ),
    );
  }
}
