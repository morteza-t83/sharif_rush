import 'package:flutter/foundation.dart';

import '../models/game_configuration.dart';
import '../models/player_profile.dart';
import '../models/run_state.dart';
import '../services/profile_store.dart';

class ProfileState extends ChangeNotifier {
  ProfileState._(this._profile, this._store, this._now);

  PlayerProfile _profile;
  final ProfileStore _store;
  final DateTime Function() _now;
  final _pending = <RunResult, DateTime>{};
  // Keep the settlement marker only as long as the result is still reachable.
  final _settled = Expando<bool>();
  Future<bool>? _settlementQueue;
  bool _settlementSaveFailed = false;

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
    return ProfileState._(profile, store, now ?? DateTime.now);
  }

  Future<bool> settleRun(RunResult result) async {
    if (_settled[result] != true) {
      _pending.putIfAbsent(result, () => _now().toUtc());
    }
    await retryPendingSettlements();
    return _settled[result] == true;
  }

  Future<bool> retryPendingSettlements() {
    final previous = _settlementQueue ?? Future<void>.value();
    final update = previous.then((_) => _savePendingSettlements());
    _settlementQueue = update;
    return update;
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
