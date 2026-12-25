import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_configuration.dart';
import '../services/configuration_loader.dart';
import '../services/profile_store.dart';
import '../state/profile_state.dart';

typedef AppData = ({GameConfiguration configuration, ProfileState profile});

Future<AppData> loadAppData() async {
  final configuration = await loadConfiguration(rootBundle);
  final store = ProfileStore(await SharedPreferences.getInstance());
  return (
    configuration: configuration,
    profile: await ProfileState.open(store, configuration),
  );
}
