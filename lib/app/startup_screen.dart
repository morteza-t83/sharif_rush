import 'package:flutter/material.dart';

class StartupScreen extends StatelessWidget {
  const StartupScreen({
    super.key,
    required this.isLoading,
    required this.unreadableProfile,
    required this.onRetry,
    required this.onRecover,
  });

  final bool isLoading;
  final bool unreadableProfile;
  final VoidCallback onRetry;
  final VoidCallback onRecover;

  Future<void> _confirmRecovery(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ساخت پروفایل تازه؟'),
        content: const Text(
          'یک نسخه از دادهٔ پروفایل قبلی در دستگاه نگه داشته می‌شود. بازی با پیشرفت صفر شروع می‌شود.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ساخت پروفایل تازه'),
          ),
        ],
      ),
    );
    if (context.mounted && confirmed == true) onRecover();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: isLoading
            ? const CircularProgressIndicator()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      unreadableProfile
                          ? 'پروفایل ذخیره‌شده خوانده نشد.'
                          : 'بارگذاری بازی انجام نشد.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: onRetry,
                      child: const Text('تلاش دوباره'),
                    ),
                    if (unreadableProfile)
                      TextButton(
                        onPressed: () => _confirmRecovery(context),
                        child: const Text('ساخت پروفایل تازه'),
                      ),
                  ],
                ),
              ),
      ),
    ),
  );
}
