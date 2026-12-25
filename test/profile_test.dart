import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/services/configuration_loader.dart';
import 'package:sharif_rush/services/profile_store.dart';
import 'package:sharif_rush/state/profile_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('initializes and restores the default profile', () async {
    SharedPreferences.setMockInitialValues({});
    final configuration = await loadConfiguration(rootBundle);
    final store = ProfileStore(await SharedPreferences.getInstance());
    final state = await ProfileState.open(store, configuration);
    addTearDown(state.dispose);
    final profile = state.profile;
    expect(profile.coinBalance, 0);
    expect(profile.bestScore, 0);
    expect(profile.leaderboard, isEmpty);
    expect(profile.unlockedCharacterIds, {'runner-student', 'chaser-guard'});
    expect(profile.selectedRunnerId, 'runner-student');
    expect(profile.selectedChaserId, 'chaser-guard');
    expect(profile.musicEnabled, isTrue);
    expect(profile.soundEffectsEnabled, isTrue);
    expect(store.load()!.toJson(), profile.toJson());
  });

  test(
    'restores balance, selections, records and separate audio settings',
    () async {
      SharedPreferences.setMockInitialValues({
        'playerProfile': '''
        {"coinBalance": 75, "unlockedCharacterIds": ["runner-student", "runner-campus", "chaser-guard"],
         "selectedRunnerId": "runner-campus", "selectedChaserId": "chaser-guard",
         "leaderboard": [{"score": 120, "distance": 100.5, "collectedCoins": 10,
                          "recordedAt": "2026-01-01T00:00:00Z"}],
         "musicEnabled": false, "soundEffectsEnabled": true}
      ''',
      });
      final configuration = await loadConfiguration(rootBundle);
      final store = ProfileStore(await SharedPreferences.getInstance());
      final state = await ProfileState.open(store, configuration);
      addTearDown(state.dispose);
      expect(state.profile.coinBalance, 75);
      expect(state.profile.bestScore, 120);
      expect(state.profile.selectedRunnerId, 'runner-campus');
      expect(state.profile.musicEnabled, isFalse);
      expect(state.profile.soundEffectsEnabled, isTrue);
    },
  );
}
