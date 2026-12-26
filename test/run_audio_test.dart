import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharif_rush/models/run_state.dart';
import 'package:sharif_rush/services/run_audio.dart';

void main() {
  test('a pickup burst overlaps without replaying busy voices', () async {
    final players = <_Player>[];
    final audio = FlameRunAudio(
      createPlayer: () {
        final player = _Player();
        players.add(player);
        return player;
      },
    );
    audio.start(soundEffectsEnabled: true);
    await pumpEventQueue();

    for (var pickup = 0; pickup < 5; pickup++) {
      audio.play(RunSound.collection);
    }
    await pumpEventQueue();
    final collection = players.where(
      (player) => player.file == 'collection.wav',
    );
    expect(collection.where((player) => player.active), hasLength(5));
    expect(
      collection.map((player) => player.starts).reduce((a, b) => a + b),
      5,
    );

    for (final player in collection) {
      if (player.active) player.complete();
    }
    await pumpEventQueue();
    audio.play(RunSound.collection);
    await pumpEventQueue();
    expect(collection.where((player) => player.active), hasLength(1));
    expect(
      collection.map((player) => player.starts).reduce((a, b) => a + b),
      6,
    );
    audio.dispose();
    await pumpEventQueue();
  });

  test('collection saturation leaves room for other cues and never queues a pickup', () async {
    final players = <_Player>[];
    final audio = FlameRunAudio(
      createPlayer: () {
        final player = _Player();
        players.add(player);
        return player;
      },
    );
    audio.start(soundEffectsEnabled: true);
    await pumpEventQueue();

    for (var pickup = 0; pickup < 9; pickup++) {
      audio.play(RunSound.collection);
    }
    audio.play(RunSound.damage);
    audio.play(RunSound.powerUp);
    await pumpEventQueue();

    final collection = players.where(
      (player) => player.file == 'collection.wav',
    );
    expect(collection.where((player) => player.active), hasLength(8));
    expect(
      players
          .singleWhere((player) => player.file == 'damage.wav' && player.active)
          .starts,
      1,
    );
    expect(
      players
          .singleWhere(
            (player) => player.file == 'power-up.wav' && player.active,
          )
          .starts,
      1,
    );
    for (final player in collection) {
      player.complete();
    }
    await pumpEventQueue();
    expect(collection.any((player) => player.active), isFalse);

    audio.dispose();
    await pumpEventQueue();
  });

  test('music retains its player and source across run controls and lifecycle suspension', () async {
    final players = <_Player>[];
    final audio = FlameRunAudio(
      createPlayer: () {
        final player = _Player();
        players.add(player);
        return player;
      },
    );
    audio.setMusicEnabled(true);
    await pumpEventQueue();
    final music = players.single;
    expect(music.file, 'campus-loop.ogg');
    expect(music.active, isTrue);

    audio.start(soundEffectsEnabled: false);
    audio.play(RunSound.collection);
    audio.pause();
    audio.reset();
    await pumpEventQueue();
    expect(players, [music]);
    expect(music.active, isTrue);
    expect(music.starts, 1);

    audio.setMusicEnabled(false);
    await pumpEventQueue();
    expect(music.active, isFalse);
    audio.setMusicEnabled(true);
    await pumpEventQueue();
    expect(players, [music]);
    expect(music.sourceLoads, 1);
    expect(music.active, isTrue);

    audio.dispose();
    await pumpEventQueue();
  });
}

class _Player implements AudioPlayer {
  final _complete = StreamController<void>.broadcast();
  var starts = 0;
  var sourceLoads = 0;
  var active = false;
  String? file;

  @override
  Stream<void> get onPlayerComplete => _complete.stream;

  @override
  Future<void> setSource(Source source) async {
    file = (source as AssetSource).path;
    sourceLoads++;
  }

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> resume() async {
    if (!active) starts++;
    active = true;
  }

  @override
  Future<void> pause() async => active = false;

  @override
  Future<void> stop() async => active = false;

  @override
  Future<void> dispose() => _complete.close();

  void complete() {
    active = false;
    _complete.add(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
