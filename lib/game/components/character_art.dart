import 'dart:ui';

void drawCharacter(Canvas canvas, Color shirtColor, {double step = 0}) {
  final shadow = Paint()..color = const Color(0x550D2130);
  final trousers = Paint()
    ..color = const Color(0xFF243447)
    ..strokeWidth = .12
    ..strokeCap = StrokeCap.round;
  final shirt = Paint()..color = shirtColor;
  final hair = Paint()..color = const Color(0xFF332823);
  final skin = Paint()..color = const Color(0xFFDAA477);

  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: .68, height: .16),
    shadow,
  );
  canvas.drawLine(Offset(-.11, -.40), Offset(-.16, -.14 + step), trousers);
  canvas.drawLine(Offset(.11, -.40), Offset(.16, -.14 - step), trousers);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(-.25, -.78, .25, -.32),
      const Radius.circular(.12),
    ),
    shirt,
  );
  canvas.drawCircle(const Offset(0, -.88), .17, skin);
  canvas.drawOval(const Rect.fromLTRB(-.18, -1.08, .18, -.82), hair);
}
