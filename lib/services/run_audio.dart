import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import '../models/run_state.dart';

// AudioPlayer defaults to requesting Android audio focus per player. Losing
// that focus pauses a voice without completing it, so all game players mix.
final _mixingContext = AudioContextConfig(
  focus: AudioContextConfigFocus.mixWithOthers,
).build();

abstract interface class RunAudio {
  void setMusicEnabled(bool enabled);
  void prepareEffects();
  void start({required bool soundEffectsEnabled});
  void pause();
  void reset();
  void play(RunSound sound);
  void dispose();
}

class FlameRunAudio implements RunAudio {
  FlameRunAudio({AudioPlayer Function()? createPlayer})
    : _createPlayer = createPlayer ?? _newPlayer;

  static const _musicFile = 'campus-loop.ogg';
  static const _effectFiles = {
    RunSound.collection: 'collection.wav',
    RunSound.damage: 'damage.wav',
    RunSound.powerUp: 'power-up.wav',
  };

  final AudioPlayer Function() _createPlayer;
  final _voices = <RunSound, List<_EffectVoice>>{};
  AudioPlayer? _music;
  Future<void> _musicCommand = Future.value();
  bool _musicEnabled = false;
  bool _musicPrepared = false;
  bool _effectsEnabled = false;

  static AudioPlayer _newPlayer() => AudioPlayer()
    ..audioCache = FlameAudio.audioCache
    ..positionUpdater = null;

  @override
  void setMusicEnabled(bool enabled) {
    if (_musicEnabled == enabled) return;
    _musicEnabled = enabled;
    _musicCommand = _musicCommand
        .then((_) async {
          if (_musicEnabled != enabled) return;
          if (!enabled) {
            if (_musicPrepared) await _music!.pause();
            return;
          }

          final player = _music ??= _createPlayer();
          if (!_musicPrepared) {
            await player.setAudioContext(_mixingContext);
            await player.setReleaseMode(ReleaseMode.loop);
            await player.setVolume(.45);
            await player.setSource(AssetSource(_musicFile));
            _musicPrepared = true;
          }
          if (_musicEnabled) await player.resume();
        })
        .catchError(_reportAudioFailure);
  }

  @override
  void prepareEffects() {
    if (_voices.isNotEmpty) return;
    for (final entry in _effectFiles.entries) {
      // A dense group and magnet attraction can overlap. Reserve eight
      // collection voices and keep damage/power-up capacity independent.
      final voiceCount = entry.key == RunSound.collection ? 8 : 2;
      final voices = _voices[entry.key] = [];
      for (var index = 0; index < voiceCount; index++) {
        // Load the asset into Flame's shared cache before the other voices
        // open the same file.
        voices.add(
          _EffectVoice(
            _createPlayer(),
            entry.value,
            after: voices.firstOrNull?.ready,
          ),
        );
      }
    }
  }

  @override
  void start({required bool soundEffectsEnabled}) {
    if (!soundEffectsEnabled) {
      reset();
      return;
    }

    _effectsEnabled = true;
    prepareEffects();
    for (final voice in _voices.values.expand((voices) => voices)) {
      voice.resume();
    }
  }

  @override
  void pause() {
    _effectsEnabled = false;
    for (final voice in _voices.values.expand((voices) => voices)) {
      voice.pause();
    }
  }

  @override
  void reset() {
    _effectsEnabled = false;
    for (final voice in _voices.values.expand((voices) => voices)) {
      voice.reset();
    }
  }

  @override
  void play(RunSound sound) {
    if (!_effectsEnabled) return;
    final voices = _voices[sound]!;
    final available = voices.indexWhere((voice) => voice.tryPlay());
    if (available >= 0) voices.add(voices.removeAt(available));
  }

  @override
  void dispose() {
    setMusicEnabled(false);
    unawaited(
      _musicCommand
          .then((_) => _music?.dispose())
          .catchError(_reportAudioFailure),
    );
    for (final voice in _voices.values.expand((voices) => voices)) {
      voice.dispose();
    }
    _voices.clear();
    _effectsEnabled = false;
  }
}

class _EffectVoice {
  _EffectVoice(this._player, this._file, {Future<void>? after}) {
    _complete = _player.onPlayerComplete.listen((_) {
      if (!_resetting) _reserved = false;
    });
    ready = (after ?? Future<void>.value())
        .then((_) => _prepare())
        .catchError(_reportAudioFailure);
    _command = ready;
  }

  final AudioPlayer _player;
  final String _file;
  late final StreamSubscription<void> _complete;
  late final Future<void> ready;
  late Future<void> _command;
  bool _prepared = false;
  bool _reserved = false;
  bool _paused = false;
  bool _resetting = false;
  int _generation = 0;

  Future<void> _prepare() async {
    await _player.setAudioContext(_mixingContext);
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.setVolume(.7);
    await _player.setSource(AssetSource(_file));
    _prepared = true;
  }

  bool tryPlay() {
    if (_reserved || _resetting) return false;
    _reserved = true;
    final generation = _generation;
    _enqueue(() async {
      try {
        if (generation != _generation) return;
        if (!_prepared) await _prepare();
        if (generation == _generation && !_paused) await _player.resume();
      } catch (_) {
        _reserved = false;
        rethrow;
      }
    });
    return true;
  }

  void pause() {
    _paused = true;
    if (_reserved) _enqueue(_player.pause);
  }

  void resume() {
    if (!_paused) return;
    _paused = false;
    if (_reserved && !_resetting) {
      _enqueue(() async {
        if (_reserved && !_paused) await _player.resume();
      });
    }
  }

  void reset() {
    _generation++;
    _paused = false;
    if (!_reserved || _resetting) return;
    _resetting = true;
    _enqueue(() async {
      try {
        await _player.stop();
      } finally {
        _resetting = false;
        _reserved = false;
      }
    });
  }

  void dispose() {
    _generation++;
    _enqueue(() async {
      await _complete.cancel();
      await _player.dispose();
    });
  }

  // Commands only serialize a single voice's setup and lifecycle. A new
  // effect never waits for a previous effect to finish.
  void _enqueue(Future<void> Function() action) {
    _command = _command.then((_) => action()).catchError(_reportAudioFailure);
    unawaited(_command);
  }
}

void _reportAudioFailure(Object error) {
  debugPrint('Game audio unavailable: $error');
}
