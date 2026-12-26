import 'package:flutter/foundation.dart';

import '../models/game_configuration.dart';
import '../models/player_profile.dart';
import '../models/run_state.dart';
import '../services/profile_store.dart';

enum ShopResult {
  success,
  invalidCharacter,
  alreadyUnlocked,
  insufficientCoins,
  locked,
  saveFailed,
}

class ProfileState extends ChangeNotifier {
  ProfileState._(this._profile, this._store, this._configuration, this._now);

  PlayerProfile _profile;
  final ProfileStore _store;
  final GameConfiguration _configuration;
  final DateTime Function() _now;
  final _pending = <RunResult, DateTime>{};
  // Keep the settlement marker only as long as the result is still reachable.
  final _settled = Expando<bool>();
  Future<void>? _profileQueue;
  bool _settlementSaveFailed = false;

  List<CharacterDefinition> get characters => _configuration.characters;

  bool isUnlocked(CharacterDefinition character) =>
      character.price == 0 ||
      _profile.unlockedCharacterIds.contains(character.id);

  CharacterDefinition selectedCharacter(CharacterRole role) {
    final character = _characterById(_profile.selectedCharacterId(role));
    return character != null && character.role == role && isUnlocked(character)
        ? character
        : _configuration.freeCharacter(role);
  }

  CharacterDefinition? _characterById(String id) =>
      characters.where((character) => character.id == id).firstOrNull;

  PlayerProfile get profile => _profile;
  bool get settlementSaveFailed => _settlementSaveFailed;

  static Future<ProfileState> open(
    ProfileStore store,
    GameConfiguration configuration, {
    DateTime Function()? now,
  }) async {
    final saved = store.load();
    final profile = saved ?? PlayerProfile.fresh(configuration);
    if (saved == null) await store.save(profile);
    return ProfileState._(profile, store, configuration, now ?? DateTime.now);
  }

  Future<bool> settleRun(RunResult result) async {
    if (_settled[result] != true) {
      _pending.putIfAbsent(result, () => _now().toUtc());
    }
    await retryPendingSettlements();
    return _settled[result] == true;
  }

  Future<bool> retryPendingSettlements() =>
      _enqueueProfileUpdate(_savePendingSettlements);

  Future<ShopResult> purchaseCharacter(String id) =>
      _enqueueProfileUpdate(() async {
        final character = _characterById(id);
        if (character == null) return ShopResult.invalidCharacter;
        if (isUnlocked(character)) return ShopResult.alreadyUnlocked;
        if (_profile.coinBalance < character.price) {
          return ShopResult.insufficientCoins;
        }
        return await _saveProfileUpdate(
              _profile.withPurchasedCharacter(character),
            )
            ? ShopResult.success
            : ShopResult.saveFailed;
      });

  Future<ShopResult> selectCharacter(CharacterRole role, String id) =>
      _enqueueProfileUpdate(() async {
        final character = _characterById(id);
        if (character == null || character.role != role) {
          return ShopResult.invalidCharacter;
        }
        if (!isUnlocked(character)) return ShopResult.locked;
        if (_profile.selectedCharacterId(role) == id) return ShopResult.success;
        return await _saveProfileUpdate(
              _profile.withSelectedCharacter(character),
            )
            ? ShopResult.success
            : ShopResult.saveFailed;
      });

  Future<bool> setAudioPreferences({
    bool? musicEnabled,
    bool? soundEffectsEnabled,
  }) => _enqueueProfileUpdate(() {
    if ((musicEnabled ?? _profile.musicEnabled) == _profile.musicEnabled &&
        (soundEffectsEnabled ?? _profile.soundEffectsEnabled) ==
            _profile.soundEffectsEnabled) {
      return Future.value(true);
    }
    return _saveProfileUpdate(
      _profile.withAudioPreferences(
        musicEnabled: musicEnabled,
        soundEffectsEnabled: soundEffectsEnabled,
      ),
    );
  });

  Future<T> _enqueueProfileUpdate<T>(Future<T> Function() action) {
    final previous = _profileQueue ?? Future<void>.value();
    final update = previous.then((_) => action());
    _profileQueue = update.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return update;
  }

  Future<ShopResult> _saveShopUpdate(PlayerProfile updated) async =>
      await _saveProfileUpdate(updated)
      ? ShopResult.success
      : ShopResult.saveFailed;

  Future<bool> _saveProfileUpdate(PlayerProfile updated) async {
    try {
      await _store.save(updated);
    } catch (_) {
      return false;
    }
    _profile = updated;
    notifyListeners();
    return true;
  }

  Future<bool> _savePendingSettlements() async {
    if (_pending.isEmpty) return true;
    while (_pending.isNotEmpty) {
      // Keep later results behind a failed save to preserve recording order.
      final result = _pending.keys.first;
      final updated = _profile.withSettledRun(result, _pending[result]!);
      try {
        await _store.save(updated);
      } catch (_) {
        _settlementSaveFailed = true;
        notifyListeners();
        return false;
      }
      _profile = updated;
      _settled[result] = true;
      _pending.remove(result);
    }
    _settlementSaveFailed = false;
    notifyListeners();
    return true;
  }
}
