import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../game/overlays/game_over_overlay.dart';
import '../game/overlays/run_hud.dart';
import '../game/sharif_rush_game.dart';
import '../state/profile_state.dart';
import 'settlement_save_notice.dart';

class RunScreen extends StatefulWidget {
  const RunScreen({super.key, required this.createGame, required this.profile});

  final SharifRushGame Function() createGame;
  final ProfileState profile;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  late SharifRushGame _game;
  double? _swipeStartX;

  @override
  void initState() {
    super.initState();
    _game = _newGame();
  }

  SharifRushGame _newGame() =>
      widget.createGame()..display.addListener(_settleOnGameOver);

  void _settleOnGameOver() {
    if (_game.isGameOver) _settleRun();
  }

  void _settleRun() => unawaited(widget.profile.settleRun(_game.finishRun()));

  void _restart() {
    _settleRun();
    _game.display.removeListener(_settleOnGameOver);
    setState(() {
      _swipeStartX = null;
      _game = _newGame();
    });
  }

  @override
  void dispose() {
    _game.display.removeListener(_settleOnGameOver);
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
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _settleRun();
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
            ValueListenableBuilder(
              valueListenable: _game.display,
              builder: (context, run, child) => _game.isGameOver
                  ? ListenableBuilder(
                      listenable: widget.profile,
                      builder: (context, child) => GameOverOverlay(
                        score: run.score,
                        bestScore: widget.profile.profile.bestScore,
                        collectedCoins: run.collectedCoins,
                        onRestart: _restart,
                        onMenu: () => Navigator.of(context).pop(),
                        saveNotice: child!,
                      ),
                      child: SettlementSaveNotice(profile: widget.profile),
                    )
                  : child!,
              child: Align(
                alignment: Alignment.topCenter,
                child: RunHud(
                  display: _game.display,
                  isPaused: _game.manuallyPaused,
                  onTogglePause: () => setState(_game.togglePause),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
