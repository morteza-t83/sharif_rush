import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../game/overlays/game_over_overlay.dart';
import '../game/overlays/run_hud.dart';
import '../game/sharif_rush_game.dart';
import '../models/game_configuration.dart';

class RunScreen extends StatefulWidget {
  const RunScreen({super.key, required this.configuration});

  final GameConfiguration configuration;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> {
  late final _game = SharifRushGame(widget.configuration);
  double? _swipeStartX;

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
  Widget build(BuildContext context) => Scaffold(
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
            child: GameWidget(game: _game),
          ),
          ValueListenableBuilder(
            valueListenable: _game.display,
            builder: (context, run, child) => _game.isGameOver
                ? GameOverOverlay(
                    score: run.score,
                    collectedCoins: run.collectedCoins,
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
  );
}
