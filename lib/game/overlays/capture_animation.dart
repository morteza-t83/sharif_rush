import 'package:flutter/material.dart';

import '../../models/game_configuration.dart';
import '../components/character_art.dart';

class CaptureAnimation extends StatelessWidget {
  const CaptureAnimation({
    super.key,
    required this.runner,
    required this.chaser,
  });

  final CharacterDefinition runner;
  final CharacterDefinition chaser;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: 'نگهبان دونده را گرفت',
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 660),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => CustomPaint(
        size: const Size(188, 94),
        painter: _CapturePainter(runner, chaser, progress),
      ),
    ),
  );
}

class _CapturePainter extends CustomPainter {
  const _CapturePainter(this.runner, this.chaser, this.progress);

  final CharacterDefinition runner;
  final CharacterDefinition chaser;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height * .64;
    final ground = size.height * .83;
    final center = Offset(size.width / 2, ground - unit * .30);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: size.width * .75,
        height: size.height * .70,
      ),
      Paint()..color = const Color(0xFFFFE6B7),
    );
    for (final (appearance, offset, phase) in [
      (chaser, -.85 + progress * .75, progress * 9),
      (runner, .32 + progress * .11, 2.2 + progress * 6),
    ]) {
      canvas.save();
      canvas.translate(center.dx + offset * unit, ground);
      canvas.scale(unit);
      drawCharacter(
        canvas,
        appearance,
        view: CharacterView.profile,
        stride: phase,
        effort: 1 - progress,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CapturePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      runner != oldDelegate.runner ||
      chaser != oldDelegate.chaser;
}
