import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';
import '../../models/game_configuration.dart';
import '../../models/run_state.dart';

const _cream = Color(0xFFFFF1D2);
const _gold = Color(0xFFFFCC71);
const _teal = Color(0xFF9DE0C6);
const _pink = Color(0xFFFF8FAB);
const _muted = Color(0xFFC0D3D7);
const _rail = Color(0xFF4A6670);

class RunHud extends StatelessWidget {
  const RunHud({
    super.key,
    required this.display,
    required this.initialLives,
    required this.onPause,
  });

  final ValueListenable<RunDisplay> display;
  final int initialLives;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(15),
          bottomLeft: Radius.circular(10),
          bottomRight: Radius.circular(10),
        ),
        border: Border.all(color: _rail, width: 1.5),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF284652), Color(0xFF19313F)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59203141),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
        child: ValueListenableBuilder<RunDisplay>(
          valueListenable: display,
          child: IconButton(
            tooltip: 'توقف',
            onPressed: onPause,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            style: IconButton.styleFrom(
              foregroundColor: _cream,
              backgroundColor: const Color(0xFF3B5E67),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            icon: const Icon(Icons.pause_rounded),
          ),
          builder: (context, run, pauseButton) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _Metric(
                          label: 'امتیاز',
                          value: run.score,
                          color: _cream,
                          numberSize: 24,
                        ),
                        _Metric(
                          label: 'سکه',
                          value: run.collectedCoins,
                          color: _gold,
                          numberSize: 18,
                          icon: Icons.monetization_on_outlined,
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Metric(
                              label: 'جان',
                              value: run.remainingLives,
                              color: run.remainingLives == 1 ? _pink : _cream,
                              numberSize: 16,
                            ),
                            ExcludeSemantics(
                              child: Wrap(
                                spacing: 2,
                                children: [
                                  for (
                                    var index = 0;
                                    index < initialLives;
                                    index++
                                  )
                                    Icon(
                                      index < run.remainingLives
                                          ? Icons.favorite
                                          : Icons.favorite_border,
                                      color: index < run.remainingLives
                                          ? _pink
                                          : _muted,
                                      size: 12,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  pauseButton!,
                ],
              ),
              if (run.missionProgress.isNotEmpty) ...[
                const Divider(height: 10, thickness: 1, color: _rail),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    for (final entry in run.missionProgress)
                      _MissionReadout(entry: entry),
                  ],
                ),
              ],
              const SizedBox(height: 4),
              _PowerReadout(run: run),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
    required this.numberSize,
    this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final double numberSize;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 3,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (icon case final symbol?) Icon(symbol, color: color, size: 15),
      Text.rich(
        TextSpan(
          text: '$label: ',
          children: [
            TextSpan(
              text: persianDigits(value),
              style: TextStyle(
                color: color,
                fontSize: numberSize,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        style: const TextStyle(color: _muted, fontSize: 12),
      ),
    ],
  );
}

class _MissionReadout extends StatelessWidget {
  const _MissionReadout({required this.entry});

  final MissionProgress entry;

  @override
  Widget build(BuildContext context) {
    final label = switch (entry.mission.objective) {
      MissionObjective.books => 'کتاب',
      MissionObjective.survival => 'زمان (ثانیه)',
      MissionObjective.distance => 'مسافت (متر)',
      MissionObjective.coins => 'سکهٔ آیتم',
      MissionObjective.powerUps => 'قدرت ویژه',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ${persianDigits(entry.progress)} از ${persianDigits(entry.mission.target)}'
          '${entry.isComplete ? ' ✓' : ''}',
          style: TextStyle(
            color: entry.isComplete ? _teal : _muted,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        ExcludeSemantics(
          child: SizedBox(
            width: 54,
            child: LinearProgressIndicator(
              value: (entry.progress / entry.mission.target).clamp(0, 1),
              minHeight: 3,
              valueColor: const AlwaysStoppedAnimation(_teal),
              backgroundColor: _rail,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ],
    );
  }
}

class _PowerReadout extends StatelessWidget {
  const _PowerReadout({required this.run});

  final RunDisplay run;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 150),
    child: Wrap(
      key: ValueKey((
        run.shieldActive,
        run.magnetRemaining > 0,
        run.pickupFeedback,
      )),
      spacing: 12,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (run.shieldActive)
          const Text('سپر فعال', style: TextStyle(color: _teal, fontSize: 12)),
        if (run.magnetRemaining > 0)
          Text(
            'آهنربا: ${persianDigits(run.magnetRemaining.ceil())} ثانیه',
            style: const TextStyle(color: _pink, fontSize: 12),
          ),
        if (run.pickupFeedback case final feedback?)
          Text(switch (feedback) {
            PickupFeedback.shieldActivated => 'سپر دریافت شد',
            PickupFeedback.shieldConsumed => 'سپر برخورد را دفع کرد',
            PickupFeedback.magnetActivated => 'آهنربا فعال شد',
            PickupFeedback.coins => 'سکه دریافت شد',
          }, style: const TextStyle(color: _gold, fontSize: 12)),
      ],
    ),
  );
}
