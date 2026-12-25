import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_profile.dart';

class ProfileStore {
  ProfileStore(this._preferences);

  static const _key = 'playerProfile';
  final SharedPreferences _preferences;

  PlayerProfile? load() {
    final source = _preferences.getString(_key);
    if (source == null) return null;
    return PlayerProfile.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  Future<void> save(PlayerProfile profile) async {
    final source = jsonEncode(profile.toJson());
    try {
      if (!await _preferences.setString(_key, source)) {
        throw StateError('Unable to save the player profile');
      }
    } catch (_) {
      // The legacy preferences API updates its cache before writing to disk.
      await _preferences.reload();
      rethrow;
    }
  }
}
