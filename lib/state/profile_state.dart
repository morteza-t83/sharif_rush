import 'package:flutter/foundation.dart';

import '../models/game_configuration.dart';
import '../models/player_profile.dart';
import '../services/profile_store.dart';

class ProfileState extends ChangeNotifier {
  ProfileState._(this._profile);

  final PlayerProfile _profile;
  PlayerProfile get profile => _profile;

  static Future<ProfileState> open(
    ProfileStore store,
    GameConfiguration configuration,
  ) async {
    final saved = store.load();
    if (saved != null) return ProfileState._(saved);

    final profile = PlayerProfile.fresh(configuration);
    await store.save(profile);
    return ProfileState._(profile);
  }
}
