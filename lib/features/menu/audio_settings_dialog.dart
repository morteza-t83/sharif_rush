import 'package:flutter/material.dart';

import '../../state/profile_state.dart';

class AudioSettingsDialog extends StatefulWidget {
  const AudioSettingsDialog({super.key, required this.profile});

  final ProfileState profile;

  @override
  State<AudioSettingsDialog> createState() => _AudioSettingsDialogState();
}

class _AudioSettingsDialogState extends State<AudioSettingsDialog> {
  bool _saving = false;
  bool _saveFailed = false;

  Future<void> _save({bool? musicEnabled, bool? soundEffectsEnabled}) async {
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    final saved = await widget.profile.setAudioPreferences(
      musicEnabled: musicEnabled,
      soundEffectsEnabled: soundEffectsEnabled,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveFailed = !saved;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('تنظیمات صدا'),
    scrollable: true,
    content: ListenableBuilder(
      listenable: widget.profile,
      builder: (context, _) {
        final profile = widget.profile.profile;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('موسیقی'),
              value: profile.musicEnabled,
              onChanged: _saving ? null : (value) => _save(musicEnabled: value),
            ),
            SwitchListTile(
              title: const Text('جلوه‌های صوتی'),
              value: profile.soundEffectsEnabled,
              onChanged: _saving
                  ? null
                  : (value) => _save(soundEffectsEnabled: value),
            ),
            if (_saveFailed) const Text('ذخیره نشد. دوباره تلاش کنید.'),
          ],
        );
      },
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('بستن'),
      ),
    ],
  );
}
