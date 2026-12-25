import 'package:flutter/material.dart';

import '../../state/profile_state.dart';

class MainMenu extends StatelessWidget {
  const MainMenu({super.key, required this.profile, required this.onStart});

  final ProfileState profile;
  final void Function(BuildContext) onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('دوندگی شریف', style: theme.textTheme.headlineLarge),
                  const SizedBox(height: 12),
                  const Text('برای تغییر مسیر، به چپ یا راست بکشید.'),
                  const SizedBox(height: 32),
                  ListenableBuilder(
                    listenable: profile,
                    builder: (context, child) {
                      final player = profile.profile;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'بهترین امتیاز: ${_persianDigits(player.bestScore)}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'موجودی سکه: ${_persianDigits(player.coinBalance)}',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => onStart(context),
                    child: const Text('شروع'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _persianDigits(int number) {
  const digits = '۰۱۲۳۴۵۶۷۸۹';
  return number.toString().replaceAllMapped(
    RegExp(r'[0-9]'),
    (match) => digits[int.parse(match[0]!)],
  );
}
