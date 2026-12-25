import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/models/game_configuration.dart';
import 'package:sharif_rush/models/run_state.dart';
import 'package:sharif_rush/services/configuration_loader.dart';
import 'package:sharif_rush/state/profile_state.dart';

import 'support/test_profile_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a purchase requires permanent coins and deducts the price once',
    () async {
      SharedPreferences.setMockInitialValues({});
      final configuration = await loadConfiguration(rootBundle);
      final store = TestProfileStore(await SharedPreferences.getInstance());
      final state = await ProfileState.open(store, configuration);
      addTearDown(state.dispose);

      expect(
        await state.purchaseCharacter('runner-campus'),
        ShopResult.insufficientCoins,
      );
      await state.settleRun(
        RunResult(score: 0, distance: 0, collectedCoins: 500),
      );
      expect(
        await state.purchaseCharacter('runner-campus'),
        ShopResult.success,
      );
      expect(
        await state.purchaseCharacter('runner-campus'),
        ShopResult.alreadyUnlocked,
      );
      expect(state.profile.coinBalance, 0);
      expect(state.profile.unlockedCharacterIds, contains('runner-campus'));
      expect(
        state.selectedCharacter(CharacterRole.runner).id,
        'runner-student',
      );
    },
  );

  test('failed saves preserve the confirmed profile and queued updates use the latest balance', () async {
    SharedPreferences.setMockInitialValues({});
    final configuration = await loadConfiguration(rootBundle);
    final preferences = await SharedPreferences.getInstance();
    final store = TestProfileStore(preferences);
    final state = await ProfileState.open(store, configuration);
    addTearDown(state.dispose);

    await state.settleRun(
      RunResult(score: 0, distance: 0, collectedCoins: 700),
    );
    expect(
      await state.selectCharacter(CharacterRole.chaser, 'runner-student'),
      ShopResult.invalidCharacter,
    );
    expect(
      await state.selectCharacter(CharacterRole.chaser, 'chaser-campus'),
      ShopResult.locked,
    );

    store.beforeSave = () async => throw StateError('Save failed');
    expect(
      await state.purchaseCharacter('runner-campus'),
      ShopResult.saveFailed,
    );
    expect(state.profile.coinBalance, 700);
    expect(
      state.profile.unlockedCharacterIds,
      isNot(contains('runner-campus')),
    );
    expect(store.load()!.coinBalance, 700);

    final started = Completer<void>();
    final release = Completer<void>();
    var saves = 0;
    store.beforeSave = () async {
      if (++saves == 1) started.complete();
      await release.future;
    };
    final purchase = state.purchaseCharacter('runner-campus');
    await started.future;
    final duplicate = state.purchaseCharacter('runner-campus');
    final competing = state.purchaseCharacter('chaser-campus');
    final settlement = state.settleRun(
      RunResult(score: 10, distance: 10, collectedCoins: 300),
    );
    expect(saves, 1);
    expect(state.profile.coinBalance, 700);
    release.complete();
    expect(await purchase, ShopResult.success);
    expect(await duplicate, ShopResult.alreadyUnlocked);
    expect(await competing, ShopResult.insufficientCoins);
    expect(await settlement, isTrue);
    expect(state.profile.coinBalance, 500);

    expect(await state.purchaseCharacter('chaser-campus'), ShopResult.success);
    expect(
      await state.selectCharacter(CharacterRole.runner, 'runner-campus'),
      ShopResult.success,
    );
    expect(state.selectedCharacter(CharacterRole.chaser).id, 'chaser-guard');
    store.beforeSave = () async => throw StateError('Save failed');
    expect(
      await state.selectCharacter(CharacterRole.chaser, 'chaser-campus'),
      ShopResult.saveFailed,
    );
    expect(state.selectedCharacter(CharacterRole.chaser).id, 'chaser-guard');
    store.beforeSave = null;
    expect(
      await state.selectCharacter(CharacterRole.chaser, 'chaser-campus'),
      ShopResult.success,
    );

    await preferences.reload();
    final reopened = await ProfileState.open(store, configuration);
    addTearDown(reopened.dispose);
    expect(reopened.profile.coinBalance, 0);
    expect(reopened.profile.bestScore, 10);
    expect(
      reopened.profile.unlockedCharacterIds,
      containsAll(['runner-campus', 'chaser-campus']),
    );
    expect(
      reopened.selectedCharacter(CharacterRole.runner).id,
      'runner-campus',
    );
    expect(
      reopened.selectedCharacter(CharacterRole.chaser).id,
      'chaser-campus',
    );
  });
  test('an invalid saved selection falls back and can be replaced', () async {
    SharedPreferences.setMockInitialValues({
      'playerProfile':
          '{"coinBalance": 0, "unlockedCharacterIds": ["runner-student", "chaser-guard"],'
          '"selectedRunnerId": "chaser-guard", "selectedChaserId": "chaser-campus",'
          '"leaderboard": [], "musicEnabled": true, "soundEffectsEnabled": true}',
    });
    final configuration = await loadConfiguration(rootBundle);
    final store = TestProfileStore(await SharedPreferences.getInstance());
    final state = await ProfileState.open(store, configuration);
    addTearDown(state.dispose);

    expect(state.selectedCharacter(CharacterRole.runner).id, 'runner-student');
    expect(state.selectedCharacter(CharacterRole.chaser).id, 'chaser-guard');
    expect(
      await state.selectCharacter(CharacterRole.runner, 'runner-student'),
      ShopResult.success,
    );
    expect(
      await state.selectCharacter(CharacterRole.chaser, 'chaser-guard'),
      ShopResult.success,
    );
    expect(store.load()!.selectedRunnerId, 'runner-student');
    expect(store.load()!.selectedChaserId, 'chaser-guard');
  });
}
