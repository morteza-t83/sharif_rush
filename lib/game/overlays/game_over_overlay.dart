import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black54,
    child: Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'پایان بازی',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text('امتیاز نهایی: ${persianDigits(score)}'),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('بازگشت به منوی اصلی'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
