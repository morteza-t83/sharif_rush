import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/models/player_profile.dart';
import 'package:sharif_rush/models/run_state.dart';
import 'package:sharif_rush/services/configuration_loader.dart';
import 'package:sharif_rush/services/profile_store.dart';
import 'package:sharif_rush/state/profile_state.dart';

import 'support/test_profile_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an in-flight settlement completes after profile disposal', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = TestProfileStore(preferences);
    final configuration = await loadConfiguration(rootBundle);
    final state = await ProfileState.open(store, configuration);
    final saveStarted = Completer<void>();
    final finishSave = Completer<void>();
    store.beforeSave = () {
      saveStarted.complete();
      return finishSave.future;
    };
    final settlement = state.settleRun(
      RunResult(score: 20, distance: 10, collectedCoins: 5),
    );
    await saveStarted.future;
    state.dispose();
    finishSave.complete();
    expect(await settlement, isTrue);
    expect(store.load()!.coinBalance, 5);
  });

  test(
    'archives unreadable data only when profile recovery is requested',
    () async {
      const invalid = '{invalid';
      SharedPreferences.setMockInitialValues({'playerProfile': invalid});
      final preferences = await SharedPreferences.getInstance();
      final store = ProfileStore(preferences);
      final configuration = await loadConfiguration(rootBundle);

      await expectLater(
        ProfileState.open(store, configuration),
        throwsA(isA<UnreadablePlayerProfile>()),
      );
      expect(preferences.getString('playerProfile'), invalid);
      expect(preferences.getStringList('unreadablePlayerProfiles'), isNull);

      final replacement = PlayerProfile.fresh(configuration);
      await store.recoverUnreadableProfile(replacement);
      final state = await ProfileState.open(store, configuration);
      expect(state.profile.coinBalance, 0);
      expect(preferences.getStringList('unreadablePlayerProfiles'), [
        '"{invalid"',
      ]);

      await state.settleRun(
        RunResult(score: 20, distance: 10, collectedCoins: 5),
      );
      await store.recoverUnreadableProfile(replacement);
      expect(store.load()!.coinBalance, 5);
      expect(
        preferences.getStringList('unreadablePlayerProfiles'),
        hasLength(1),
      );
    },
  );

  test('settles each run once and restores its coins and record', () async {
    SharedPreferences.setMockInitialValues({});
    final configuration = await loadConfiguration(rootBundle);
    final preferences = await SharedPreferences.getInstance();
    final store = ProfileStore(preferences);
    final recordedAt = DateTime.utc(2026, 1, 2);
    final state = await ProfileState.open(
      store,
      configuration,
      now: () => recordedAt,
    );
    addTearDown(state.dispose);
    final first = RunResult(score: 21, distance: 15.5, collectedCoins: 3);
    final second = RunResult(score: 21, distance: 15.5, collectedCoins: 3);

    expect(await state.settleRun(first), isTrue);
    expect(await state.settleRun(first), isTrue);
    expect(await state.settleRun(second), isTrue);
    await preferences.reload();
    final restored = await ProfileState.open(store, configuration);
    addTearDown(restored.dispose);
    expect(restored.profile.coinBalance, 6);
    expect(restored.profile.bestScore, 21);
    expect(restored.profile.leaderboard, [
      (score: 21, distance: 15.5, collectedCoins: 3, recordedAt: recordedAt),
      (score: 21, distance: 15.5, collectedCoins: 3, recordedAt: recordedAt),
    ]);
  });

  test('retains failed results and serializes conflicting retries', () async {
    SharedPreferences.setMockInitialValues({});
    final configuration = await loadConfiguration(rootBundle);
    final store = TestProfileStore(await SharedPreferences.getInstance());
    final start = DateTime.utc(2026, 1, 2);
    var now = start;
    final state = await ProfileState.open(store, configuration, now: () => now);
    addTearDown(state.dispose);
    final first = RunResult(
      score: 20,
      distance: 12,
      collectedCoins: 4,
      missionRewardCoins: 50,
    );
    final second = RunResult(score: 20, distance: 16, collectedCoins: 2);

    store.beforeSave = () async => throw StateError('Save failed');
    expect(await state.settleRun(first), isFalse);
    expect(state.settlementSaveFailed, isTrue);
    expect(state.profile.coinBalance, 0);
    expect(state.profile.leaderboard, isEmpty);
    expect(store.load()!.coinBalance, 0);

    final saveStarted = Completer<void>();
    final unblock = Completer<void>();
    var attempts = 0;
    store.beforeSave = () async {
      if (++attempts == 1) saveStarted.complete();
      await unblock.future;
    };
    now = start.add(const Duration(days: 1));
    final retry = state.retryPendingSettlements();
    await saveStarted.future;
    final settle = state.settleRun(second);
    final duplicate = state.settleRun(first);
    await Future<void>.delayed(Duration.zero);
    expect(attempts, 1);
    expect(state.profile.coinBalance, 0);

    unblock.complete();
    expect(await Future.wait([retry, settle, duplicate]), everyElement(isTrue));
    expect(attempts, 2);
    expect(state.settlementSaveFailed, isFalse);
    expect(state.profile.coinBalance, 56);
    expect(state.profile.leaderboard.map((entry) => entry.distance), [12, 16]);
    expect(state.profile.leaderboard.map((entry) => entry.recordedAt), [
      start,
      now,
    ]);
    expect(store.load()!.toJson(), state.profile.toJson());
  });

  test(
    'keeps the top ten positive scores in recording order on ties',
    () async {
      SharedPreferences.setMockInitialValues({});
      final configuration = await loadConfiguration(rootBundle);
      final store = ProfileStore(await SharedPreferences.getInstance());
      final state = await ProfileState.open(store, configuration);
      addTearDown(state.dispose);
      expect(
        await state.settleRun(
          RunResult(score: 0, distance: 0.7, collectedCoins: 0),
        ),
        isTrue,
      );
      expect(state.profile.leaderboard, isEmpty);
      expect(state.profile.bestScore, 0);
      for (final (score, distance) in [
        (3, 3.1),
        (8, 8.0),
        (3, 3.2),
        (12, 12.0),
        (11, 11.0),
        (10, 10.0),
        (9, 9.0),
        (7, 7.0),
        (6, 6.0),
        (5, 5.0),
        (4, 4.0),
        (3, 3.3),
      ]) {
        expect(
          await state.settleRun(
            RunResult(score: score, distance: distance, collectedCoins: 0),
          ),
          isTrue,
        );
      }
      expect(state.profile.bestScore, 12);
      expect(state.profile.leaderboard.map((entry) => entry.score), [
        12,
        11,
        10,
        9,
        8,
        7,
        6,
        5,
        4,
        3,
      ]);
      expect(state.profile.leaderboard.last.distance, 3.1);
    },
  );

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
