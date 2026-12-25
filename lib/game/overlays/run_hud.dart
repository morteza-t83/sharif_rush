import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';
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
            child!,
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
