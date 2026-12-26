import 'dart:ui';

/// Solid U-shaped magnet shared by the pickup and the active effect.
void drawMagnet(Canvas canvas) {
  final path = Path()
    ..moveTo(-.125, -.145)
    ..lineTo(-.125, .025)
    ..cubicTo(-.125, .186, .125, .186, .125, .025)
    ..lineTo(.125, -.145);
  final paint = Paint()..style = PaintingStyle.stroke;
  canvas.drawPath(
    path,
    paint
      ..strokeWidth = .117
      ..color = const Color(0xFF203141),
  );
  canvas.drawPath(
    path,
    paint
      ..strokeWidth = .080
      ..color = const Color(0xFFFF719D),
  );
  paint.style = PaintingStyle.fill;
  for (final x in [-.125, .125]) {
    canvas.drawRect(
      Rect.fromCenter(center: Offset(x, -.118), width: .080, height: .058),
      paint..color = const Color(0xFFFFF1D2),
    );
  }
}
