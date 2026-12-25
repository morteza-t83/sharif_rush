import 'package:flutter/material.dart';

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onMenu,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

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
                Text(
                  'توقف بازی',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                FilledButton(onPressed: onResume, child: const Text('ادامه')),
                OutlinedButton(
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
