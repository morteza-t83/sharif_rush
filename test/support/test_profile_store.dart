import 'package:sharif_rush/models/player_profile.dart';
import 'package:sharif_rush/services/profile_store.dart';

class TestProfileStore extends ProfileStore {
  TestProfileStore(super.preferences);

  Future<void> Function()? beforeSave;

  @override
  Future<void> save(PlayerProfile profile) async {
    await beforeSave?.call();
    await super.save(profile);
  }
}
