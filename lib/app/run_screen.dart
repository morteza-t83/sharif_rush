import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../game/overlays/capture_animation.dart';
import '../game/overlays/game_over_overlay.dart';
import '../game/overlays/pause_overlay.dart';
import '../game/overlays/run_hud.dart';
import '../game/sharif_rush_game.dart';
import '../models/game_configuration.dart';
import '../models/run_state.dart';
import '../services/run_audio.dart';
import '../state/profile_state.dart';
import 'settlement_save_notice.dart';

class RunScreen extends StatefulWidget {
  const RunScreen({
    super.key,
    required this.createGame,
    required this.profile,
    required this.audio,
  });

  final SharifRushGame Function() createGame;
  final ProfileState profile;
  final RunAudio audio;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> with WidgetsBindingObserver {
  late SharifRushGame _game;
  RunAudio get _audio => widget.audio;
  double? _swipeStartX;
  bool _settlementRequested = false;

  @override
  void initState() {
    super.initState();
    _game = _newGame();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
      _startAudio();
    } else {
      _game.lifecycleStateChange(lifecycle);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _game.lifecycleStateChange(state);
    if (state != AppLifecycleState.resumed &&
        _game.phase.value == RunPhase.gameOver) {
      _audio.reset();
    }
  }

  SharifRushGame _newGame() => widget.createGame()
    ..setCharacterAppearances(
      widget.profile.selectedCharacter(CharacterRole.runner),
      widget.profile.selectedCharacter(CharacterRole.chaser),
    )
    ..onFrameSounds = _playFrameSounds
    ..phase.addListener(_handlePhaseChange);

  void _startAudio() {
    final profile = widget.profile.profile;
    _audio.start(soundEffectsEnabled: profile.soundEffectsEnabled);
  }

  void _playFrameSounds(List<RunSound> sounds, {required bool endsRun}) {
    if (endsRun) {
      _audio.finishRun(sounds);
      return;
    }
    sounds.forEach(_audio.play);
  }

  void _handlePhaseChange() {
    _swipeStartX = null;
    switch (_game.phase.value) {
      case RunPhase.playing:
        _startAudio();
      case RunPhase.paused:
        _audio.pause();
      case RunPhase.gameOver:
        _settleRun();
    }
  }

  void _settleRun() {
    if (_settlementRequested) return;
    _settlementRequested = true;
    unawaited(widget.profile.settleRun(_game.finishRun()));
  }

  void _restart() {
    if (_game.phase.value == RunPhase.playing) return;
    _settleRun();
    _game.phase.removeListener(_handlePhaseChange);
    _game.onFrameSounds = null;
    _audio.reset();
    setState(() {
      _swipeStartX = null;
      _settlementRequested = false;
      _game = _newGame();
    });
    _startAudio();
  }

  void _returnToMenu() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    _settleRun();
    Navigator.of(context).pop();
  }

  Future<void> _handleBack() async {
    switch (_game.phase.value) {
      case RunPhase.playing:
        _game.pauseRun();
      case RunPhase.paused:
        final leave = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('خروج از بازی؟'),
            content: const Text(
              'نتیجهٔ این دور ذخیره می‌شود و به منوی اصلی برمی‌گردید.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('انصراف'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('خروج از بازی'),
              ),
            ],
          ),
        );
        if (leave == true) _returnToMenu();
      case RunPhase.gameOver:
        _returnToMenu();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _game.phase.removeListener(_handlePhaseChange);
    _game.onFrameSounds = null;
    _audio.reset();
    super.dispose();
  }

  void _steer(DragUpdateDetails details) {
    final startX = _swipeStartX;
    if (startX == null) return;

    final displacement = details.localPosition.dx - startX;
    if (displacement.abs() < 24) return;

    _swipeStartX = null;
    if (displacement < 0) {
      _game.swipeLeft();
    } else {
      _game.swipeRight();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) {
        _settleRun();
      } else {
        unawaited(_handleBack());
      }
    },
    child: Scaffold(
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: (details) =>
                  _swipeStartX = details.localPosition.dx,
              onHorizontalDragUpdate: _steer,
              child: GameWidget(key: ObjectKey(_game), game: _game),
            ),
            ValueListenableBuilder<RunPhase>(
              valueListenable: _game.phase,
              builder: (context, phase, child) => switch (phase) {
                RunPhase.playing => child!,
                RunPhase.paused => PauseOverlay(
                  onResume: _game.resumeRun,
                  onRestart: _restart,
                  onMenu: _returnToMenu,
                ),
                RunPhase.gameOver => _buildGameOver(),
              },
              child: Align(
                alignment: Alignment.topCenter,
                child: RunHud(
                  display: _game.display,
                  initialLives: _game.initialLives,
                  onPause: _game.pauseRun,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildGameOver() {
    final run = _game.display.value;
    return ListenableBuilder(
      listenable: widget.profile,
      builder: (context, child) => GameOverOverlay(
        capture: CaptureAnimation(
          key: ObjectKey(_game),
          runner: _game.runnerAppearance,
          chaser: _game.chaserAppearance,
        ),
        score: run.score,
        bestScore: widget.profile.profile.bestScore,
        collectedCoins: run.collectedCoins,
        missionRewardCoins: run.missionRewardCoins,
        onRestart: _restart,
        onMenu: _returnToMenu,
        saveNotice: child!,
      ),
      child: SettlementSaveNotice(profile: widget.profile),
    );
  }
}
