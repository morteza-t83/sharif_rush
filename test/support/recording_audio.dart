import 'package:sharif_rush/models/run_state.dart';
import 'package:sharif_rush/services/run_audio.dart';

class RecordingAudio implements RunAudio {
  final music = <bool>[];
  final transitions = <Object>[];
  final sounds = <RunSound>[];

  @override
  void setMusicEnabled(bool enabled) => music.add(enabled);

  @override
  void prepareEffects() {}

  @override
  void start({required bool soundEffectsEnabled}) {
    transitions.add(soundEffectsEnabled);
  }

  @override
  void pause() => transitions.add('pause');

  @override
  void reset() => transitions.add('reset');

  @override
  void play(RunSound sound) => sounds.add(sound);

  @override
  void dispose() => transitions.add('dispose');
}
