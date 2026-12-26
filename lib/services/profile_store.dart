import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_profile.dart';

class UnreadablePlayerProfile implements Exception {
  const UnreadablePlayerProfile();
}

class ProfileStore {
  ProfileStore(this._preferences);

  static const _key = 'playerProfile';
  static const _unreadableProfilesKey = 'unreadablePlayerProfiles';
  final SharedPreferences _preferences;

  PlayerProfile? load() {
    final source = _preferences.get(_key);
    if (source == null) return null;
    try {
      return PlayerProfile.fromJson(
        jsonDecode(source as String) as Map<String, dynamic>,
      );
    } on FormatException {
      throw const UnreadablePlayerProfile();
    } on TypeError {
      throw const UnreadablePlayerProfile();
    }
  }

  Future<void> recoverUnreadableProfile(PlayerProfile replacement) async {
    try {
      if (load() != null) return;
    } on UnreadablePlayerProfile {
      final archived = _preferences.getStringList(_unreadableProfilesKey) ?? [];
      final source = jsonEncode(_preferences.get(_key));
      if (!archived.contains(source)) {
        await _savePreference(
          () => _preferences.setStringList(_unreadableProfilesKey, [
            ...archived,
            source,
          ]),
        );
      }
    }
    await save(replacement);
  }

  Future<void> save(PlayerProfile profile) {
    final source = jsonEncode(profile.toJson());
    return _savePreference(() => _preferences.setString(_key, source));
  }

  Future<void> _savePreference(Future<bool> Function() write) async {
    try {
      if (!await write()) {
        throw StateError('Unable to save the player profile');
      }
    } catch (_) {
      await _preferences.reload();
      rethrow;
    }
  }
}
