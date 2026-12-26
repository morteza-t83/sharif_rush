import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import '../models/run_state.dart';

abstract interface class RunAudio {
  void start({required bool musicEnabled, required bool soundEffectsEnabled});
  void pause();
  void reset();
  void play(RunSound sound);
  void dispose();
}

class FlameRunAudio implements RunAudio {
  AudioPlayer? _music;
  AudioPlayer? _effects;
  Future<void> _commands = Future.value();
  bool _musicStarted = false;
  bool _effectsEnabled = false;
  int _playbackGeneration = 0;

  AudioPlayer _createPlayer() =>
      AudioPlayer()..audioCache = FlameAudio.audioCache;

  @override
  void start({required bool musicEnabled, required bool soundEffectsEnabled}) {
    _effectsEnabled = soundEffectsEnabled;
    final generation = _playbackGeneration;
    _enqueue(() async {
      if (generation != _playbackGeneration) return;
      await Future.wait([
        if (musicEnabled) _startMusic(generation),
        if (soundEffectsEnabled && _effects?.state == PlayerState.paused)
          _effects!.resume(),
      ]);
    });
  }

  Future<void> _startMusic(int generation) async {
    if (_musicStarted) {
      await _music!.resume();
      return;
    }
    const file = 'campus-loop.ogg';
    await FlameAudio.audioCache.load(file);
    if (generation != _playbackGeneration) return;
    final player = _music ??= _createPlayer();
    await player.setReleaseMode(ReleaseMode.loop);
    if (generation != _playbackGeneration) return;
    await player.play(AssetSource(file), volume: .45);
    _musicStarted = true;
  }

  @override
  void pause() {
    _disablePlayback();
    _enqueue(() async {
      await Future.wait([
        if (_musicStarted) _music!.pause(),
        if (_effects?.state == PlayerState.playing) _effects!.pause(),
      ]);
    });
  }

  @override
  void reset() {
    _disablePlayback();
    _enqueue(() async {
      _musicStarted = false;
      await Future.wait([
        if (_music case final player?) player.stop(),
        if (_effects case final player?) player.stop(),
      ]);
    });
  }

  @override
  void play(RunSound sound) {
    if (!_effectsEnabled) return;
    final generation = _playbackGeneration;
    _enqueue(() async {
      if (!_effectsEnabled || generation != _playbackGeneration) return;
      final file = switch (sound) {
        RunSound.collection => 'collection.wav',
        RunSound.damage => 'damage.wav',
        RunSound.powerUp => 'power-up.wav',
      };
      await FlameAudio.audioCache.load(file);
      if (generation != _playbackGeneration) return;
      final player = _effects ??= _createPlayer();
      await player.play(AssetSource(file), volume: .7);
    });
  }

  @override
  void dispose() {
    _disablePlayback();
    _enqueue(() async {
      await Future.wait([
        if (_music case final player?) player.dispose(),
        if (_effects case final player?) player.dispose(),
      ]);
      _music = null;
      _effects = null;
    });
  }

  void _disablePlayback() {
    _effectsEnabled = false;
    _playbackGeneration++;
  }

  // Keep platform commands ordered across rapid run and lifecycle transitions.
  // Stop commands invalidate pending cues, including contacts in the final frame.
  void _enqueue(Future<void> Function() command) {
    _commands = _commands.then((_) => command()).catchError((
      Object error,
      StackTrace stack,
    ) {
      debugPrint('Run audio unavailable: $error');
    });
    unawaited(_commands);
  }
}
