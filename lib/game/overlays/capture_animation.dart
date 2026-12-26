import 'dart:math' as math;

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
    label: '${chaser.name} دونده را گرفت',
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 990),
      builder: (context, progress, _) => CustomPaint(
        size: const Size(260, 138),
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
    final unit = math.min(size.height * .63, size.width * .32);
    final ground = size.height * .83;
    final center = size.width / 2;
    final approach = Curves.easeInOut.transform((progress / .59).clamp(0, 1));
    final stop = ((progress - .59) / .41).clamp(0.0, 1.0);
    final reaction = math.sin(stop * math.pi) * .75;
    final grab = Curves.easeOut.transform(((progress - .31) / .28).clamp(0, 1));
    final runnerX = center + unit * (.24 + approach * .41 + reaction * .11);
    final chaserX = center + unit * (-1.20 + approach * 1.27);
    final paint = Paint();

    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(15),
    );
    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawRect(Offset.zero & size, paint..color = const Color(0xFF254554));
    canvas.drawCircle(
      Offset(size.width * .69, size.height * .37),
      size.height * .29,
      paint..color = const Color(0xFFFFD88E),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, ground - unit * .11, size.width, size.height),
      paint..color = const Color(0xFF344E5B),
    );
    for (final (x, y, length) in [
      (0.08, .39, .21),
      (.03, .55, .28),
      (.18, .66, .13),
    ]) {
      canvas.drawLine(
        Offset(size.width * x, size.height * y),
        Offset(size.width * (x + length), size.height * y),
        paint
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.5
          ..color = const Color(0xFFFFE6B7)
              .withValues(alpha: .1 + .43 * (1 - approach)),
      );
    }

    canvas.save();
    canvas.translate(runnerX, ground);
    canvas.scale(unit);
    canvas.rotate(.14 + reaction * .26 - grab * .10);
    drawCharacter(
      canvas,
      runner,
      view: CharacterView.profile,
      stride: 1.9 + approach * 9,
      effort: 1 - grab * .84,
      startle: grab,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(chaserX, ground);
    canvas.scale(unit);
    canvas.rotate(.10 + grab * .13);
    drawCharacter(
      canvas,
      chaser,
      view: CharacterView.profile,
      stride: approach * 9,
      effort: 1 - grab * .91,
      reachForward: grab,
    );
    canvas.restore();

    if (grab > .72) {
      final grip = Offset(runnerX - unit * .10, ground - unit * .72);
      final flash = math.sin((grab - .72) / .28 * math.pi) * .45 + .6;
      paint
        ..color = const Color(0xFFFFE6A7)
        ..strokeWidth = unit * .026;
      for (final angle in [-2.4, -1.65, -.79]) {
        final outward = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          grip + outward * (unit * .12),
          grip + outward * (unit * .30 * flash),
          paint,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CapturePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      runner != oldDelegate.runner ||
      chaser != oldDelegate.chaser;
}
