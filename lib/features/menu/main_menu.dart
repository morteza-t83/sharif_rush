import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';
import '../../app/settlement_save_notice.dart';
import '../../state/profile_state.dart';
import 'audio_settings_dialog.dart';

class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
    required this.profile,
    required this.onStart,
    required this.onShop,
    required this.onLeaderboard,
  });

  final ProfileState profile;
  final void Function(BuildContext) onStart;
  final void Function(BuildContext) onShop;
  final void Function(BuildContext) onLeaderboard;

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
                  Text('فرار از شریف', style: theme.textTheme.headlineLarge),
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
                                'بهترین امتیاز: ${persianDigits(player.bestScore)}',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'موجودی سکه: ${persianDigits(player.coinBalance)}',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  SettlementSaveNotice(profile: profile),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => onStart(context),
                    child: const Text('شروع'),
                  ),
                  OutlinedButton(
                    onPressed: () => onLeaderboard(context),
                    child: const Text('جدول رکوردها'),
                  ),
                  OutlinedButton(
                    onPressed: () => onShop(context),
                    child: const Text('فروشگاه'),
                  ),
                  OutlinedButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => AudioSettingsDialog(profile: profile),
                    ),
                    child: const Text('تنظیمات صدا'),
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
