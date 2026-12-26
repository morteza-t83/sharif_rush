import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_configuration.dart';
import '../models/player_profile.dart';
import '../services/configuration_loader.dart';
import '../services/profile_store.dart';
import '../state/profile_state.dart';

typedef AppData = ({GameConfiguration configuration, ProfileState profile});

void disposeAppData(AppData data) {
  data.profile.dispose();
  _disposeImages(data.configuration);
}

void _disposeImages(GameConfiguration configuration) {
  for (final image in configuration.collectibleImages.values) {
    image.dispose();
  }
}

Future<AppData> loadAppData({bool recoverProfile = false}) async {
  final configuration = await loadConfiguration(rootBundle);
  try {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final store = ProfileStore(preferences);
    if (recoverProfile) {
      await store.recoverUnreadableProfile(PlayerProfile.fresh(configuration));
    }
    return (
      configuration: configuration,
      profile: await ProfileState.open(store, configuration),
    );
  } catch (_) {
    _disposeImages(configuration);
    rethrow;
  }
}
