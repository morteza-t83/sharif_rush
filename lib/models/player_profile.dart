import 'game_configuration.dart';
import 'run_state.dart';

typedef LeaderboardEntry = ({
  int score,
  double distance,
  int collectedCoins,
  DateTime recordedAt,
});

class PlayerProfile {
  PlayerProfile({
    required this.coinBalance,
    required Iterable<String> unlockedCharacterIds,
    required this.selectedRunnerId,
    required this.selectedChaserId,
    required Iterable<LeaderboardEntry> leaderboard,
    required this.musicEnabled,
    required this.soundEffectsEnabled,
  }) : unlockedCharacterIds = Set.unmodifiable(unlockedCharacterIds),
       leaderboard = List.unmodifiable(leaderboard);

  factory PlayerProfile.fresh(GameConfiguration configuration) {
    final runner = configuration.freeCharacter(CharacterRole.runner).id;
    final chaser = configuration.freeCharacter(CharacterRole.chaser).id;
    return PlayerProfile(
      coinBalance: 0,
      unlockedCharacterIds: [runner, chaser],
      selectedRunnerId: runner,
      selectedChaserId: chaser,
      leaderboard: [],
      musicEnabled: true,
      soundEffectsEnabled: true,
    );
  }

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    coinBalance: json['coinBalance'] as int,
    unlockedCharacterIds: (json['unlockedCharacterIds'] as List).cast<String>(),
    selectedRunnerId: json['selectedRunnerId'] as String,
    selectedChaserId: json['selectedChaserId'] as String,
    leaderboard: _readLeaderboard(json['leaderboard'] as List),
    musicEnabled: json['musicEnabled'] as bool? ?? true,
    soundEffectsEnabled: json['soundEffectsEnabled'] as bool? ?? true,
  );

  final int coinBalance;
  final Set<String> unlockedCharacterIds;
  final String selectedRunnerId;
  final String selectedChaserId;
  final List<LeaderboardEntry> leaderboard;
  final bool musicEnabled;
  final bool soundEffectsEnabled;

  int get bestScore => leaderboard.isEmpty ? 0 : leaderboard.first.score;

  String selectedCharacterId(CharacterRole role) => switch (role) {
    CharacterRole.runner => selectedRunnerId,
    CharacterRole.chaser => selectedChaserId,
  };

  PlayerProfile withSettledRun(RunResult result, DateTime recordedAt) {
    final entries = leaderboard.toList();
    if (result.score > 0) {
      // Insert after existing ties, even if the device clock changed.
      final index = entries.indexWhere((entry) => entry.score < result.score);
      entries.insert(index < 0 ? entries.length : index, (
        score: result.score,
        distance: result.distance,
        collectedCoins: result.collectedCoins,
        recordedAt: recordedAt,
      ));
    }
    return _copyWith(
      coinBalance:
          coinBalance + result.collectedCoins + result.missionRewardCoins,
      leaderboard: entries.take(_leaderboardLimit),
    );
  }

  PlayerProfile withPurchasedCharacter(CharacterDefinition character) =>
      _copyWith(
        coinBalance: coinBalance - character.price,
        unlockedCharacterIds: {...unlockedCharacterIds, character.id},
      );

  PlayerProfile withSelectedCharacter(CharacterDefinition character) =>
      _copyWith(
        selectedRunnerId: character.role == CharacterRole.runner
            ? character.id
            : null,
        selectedChaserId: character.role == CharacterRole.chaser
            ? character.id
            : null,
      );

  PlayerProfile withAudioPreferences({
    bool? musicEnabled,
    bool? soundEffectsEnabled,
  }) => _copyWith(
    musicEnabled: musicEnabled,
    soundEffectsEnabled: soundEffectsEnabled,
  );

  PlayerProfile _copyWith({
    bool? musicEnabled,
    bool? soundEffectsEnabled,
    int? coinBalance,
    Iterable<String>? unlockedCharacterIds,
    String? selectedRunnerId,
    String? selectedChaserId,
    Iterable<LeaderboardEntry>? leaderboard,
  }) => PlayerProfile(
    coinBalance: coinBalance ?? this.coinBalance,
    unlockedCharacterIds: unlockedCharacterIds ?? this.unlockedCharacterIds,
    selectedRunnerId: selectedRunnerId ?? this.selectedRunnerId,
    selectedChaserId: selectedChaserId ?? this.selectedChaserId,
    leaderboard: leaderboard ?? this.leaderboard,
    musicEnabled: musicEnabled ?? this.musicEnabled,
    soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
  );

  Map<String, Object> toJson() => {
    'coinBalance': coinBalance,
    'unlockedCharacterIds': unlockedCharacterIds.toList(),
    'selectedRunnerId': selectedRunnerId,
    'selectedChaserId': selectedChaserId,
    'leaderboard': [
      for (final entry in leaderboard)
        {
          'score': entry.score,
          'distance': entry.distance,
          'collectedCoins': entry.collectedCoins,
          'recordedAt': entry.recordedAt.toIso8601String(),
        },
    ],
    'musicEnabled': musicEnabled,
    'soundEffectsEnabled': soundEffectsEnabled,
  };
}

const _leaderboardLimit = 10;

List<LeaderboardEntry> _readLeaderboard(List<dynamic> entries) {
  if (entries.length > _leaderboardLimit) {
    throw const FormatException('Leaderboard exceeds ten entries');
  }
  final leaderboard = <LeaderboardEntry>[];
  for (final value in entries) {
    final entry = value as Map<String, dynamic>;
    final score = entry['score'] as int;
    final distance = (entry['distance'] as num).toDouble();
    final collectedCoins = entry['collectedCoins'] as int;
    if (score <= 0 ||
        !distance.isFinite ||
        distance < 0 ||
        collectedCoins < 0 ||
        (leaderboard.isNotEmpty && score > leaderboard.last.score)) {
      throw const FormatException('Invalid leaderboard entry or order');
    }
    leaderboard.add((
      score: score,
      distance: distance,
      collectedCoins: collectedCoins,
      recordedAt: DateTime.parse(entry['recordedAt'] as String),
    ));
  }
  return leaderboard;
}
