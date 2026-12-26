import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import '../models/run_state.dart';

final _mixingContext = AudioContextConfig(
  focus: AudioContextConfigFocus.mixWithOthers,
).build();

abstract interface class RunAudio {
  void setMusicEnabled(bool enabled);
  void prepareEffects();
  void start({required bool soundEffectsEnabled});
  void pause();
  void finishRun(List<RunSound> sounds);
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
  int _runGeneration = 0;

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
      final voiceCount = entry.key == RunSound.collection ? 8 : 2;
      final voices = _voices[entry.key] = [];
      for (var index = 0; index < voiceCount; index++) {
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

    _runGeneration++;
    _effectsEnabled = true;
    prepareEffects();
    for (final voice in _voices.values.expand((voices) => voices)) {
      voice.resume();
    }
  }

  @override
  void pause() {
    _runGeneration++;
    _effectsEnabled = false;
    for (final voice in _voices.values.expand((voices) => voices)) {
      voice.pause();
    }
  }

  @override
  void finishRun(List<RunSound> sounds) {
    final playEnding = _effectsEnabled;
    final stopped = _stopRunEffects();
    final generation = _runGeneration;
    if (!playEnding) return;
    unawaited(
      stopped.then((_) {
        if (generation == _runGeneration) sounds.forEach(_play);
      }),
    );
  }

  @override
  void reset() => unawaited(_stopRunEffects());

  Future<void> _stopRunEffects() async {
    _runGeneration++;
    _effectsEnabled = false;
    await Future.wait(
      _voices.values.expand((voices) => voices).map((voice) => voice.reset()),
    );
  }

  @override
  void play(RunSound sound) {
    if (_effectsEnabled) _play(sound);
  }

  void _play(RunSound sound) {
    final voices = _voices[sound]!;
    final available = voices.indexWhere((voice) => voice.tryPlay());
    if (available >= 0) voices.add(voices.removeAt(available));
  }

  @override
  void dispose() {
    _runGeneration++;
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

  Future<void> reset() {
    _generation++;
    _paused = false;
    if (!_reserved || _resetting) return _command;
    _resetting = true;
    _enqueue(() async {
      try {
        await _player.stop();
      } finally {
        _resetting = false;
        _reserved = false;
      }
    });
    return _command;
  }

  void dispose() {
    _generation++;
    _enqueue(() async {
      await _complete.cancel();
      await _player.dispose();
    });
  }

  void _enqueue(Future<void> Function() action) {
    _command = _command.then((_) => action()).catchError(_reportAudioFailure);
    unawaited(_command);
  }
}

void _reportAudioFailure(Object error) {
  debugPrint('Game audio unavailable: $error');
}
