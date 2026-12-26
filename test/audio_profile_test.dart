import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/services/configuration_loader.dart';
import 'package:sharif_rush/services/profile_store.dart';
import 'package:sharif_rush/state/profile_state.dart';

import 'support/test_profile_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'saves independent audio preferences and restores them after reopening',
    () async {
      SharedPreferences.setMockInitialValues({});
      final configuration = await loadConfiguration(rootBundle);
      final preferences = await SharedPreferences.getInstance();
      final store = TestProfileStore(preferences);
      final state = await ProfileState.open(store, configuration);
      addTearDown(state.dispose);

      expect(await state.setAudioPreferences(musicEnabled: false), isTrue);
      expect(state.profile.soundEffectsEnabled, isTrue);
      store.beforeSave = () async => throw StateError('Save failed');
      expect(
        await state.setAudioPreferences(soundEffectsEnabled: false),
        isFalse,
      );
      expect(state.profile.soundEffectsEnabled, isTrue);

      store.beforeSave = () async {};
      final updates = await Future.wait([
        state.setAudioPreferences(soundEffectsEnabled: false),
        state.setAudioPreferences(musicEnabled: true),
      ]);
      expect(updates, [true, true]);
      await preferences.reload();
      final restored = await ProfileState.open(
        ProfileStore(preferences),
        configuration,
      );
      addTearDown(restored.dispose);
      expect(restored.profile.musicEnabled, isTrue);
      expect(restored.profile.soundEffectsEnabled, isFalse);
    },
  );
}
