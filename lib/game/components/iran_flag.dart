import 'dart:ui';

// Symmetric vector construction from the ISIRI-based Flag of Iran on Commons.
final _emblemHalf = Path()
  // Outer crescent.
  ..moveTo(1.01568, -.01556)
  ..arcToPoint(
    const Offset(.60199, .67052),
    radius: const Radius.circular(.77528),
  )
  ..arcToPoint(
    const Offset(.44435, -.74068),
    radius: const Radius.circular(1.00407),
    clockwise: false,
  )
  ..quadraticBezierTo(.42220, -.75838, .39907, -.77481)
  ..arcToPoint(
    const Offset(1.01568, -.01556),
    radius: const Radius.circular(.77576),
  )
  ..close()
  // Inner crescent.
  ..moveTo(.65590, -.04684)
  ..arcToPoint(
    const Offset(-.55711, .83422),
    radius: const Radius.circular(.92689),
  )
  ..quadraticBezierTo(-.53259, .83540, -.50784, .83540)
  ..arcToPoint(
    const Offset(.33400, -.74879),
    radius: const Radius.circular(1.01588),
    clockwise: false,
  )
  ..arcToPoint(
    const Offset(.65590, -.04684),
    radius: const Radius.circular(.92423),
  )
  ..close()
  // Upper diacritic.
  ..moveTo(.26154, -.94393)
  ..arcToPoint(const Offset(0, -.86888), radius: const Radius.circular(.14154))
  ..lineTo(-.01707, -.88603)
  ..lineTo(0, -.96931)
  ..arcToPoint(
    const Offset(.24983, -1.00020),
    radius: const Radius.circular(.13215),
    clockwise: false,
  )
  ..arcToPoint(
    const Offset(.26154, -.94393),
    radius: const Radius.circular(.14022),
  )
  ..close()
  // Central blade, joined to its reflected half at the axis.
  ..moveTo(.11993, -.71445)
  ..arcToPoint(const Offset(0, -.81025), radius: const Radius.circular(.31475))
  ..lineTo(-.05069, -.01643)
  ..lineTo(0, 1.00020)
  ..lineTo(.07883, .89167)
  ..lineTo(.11993, -.09907)
  ..close();

void drawIranFlag(Canvas canvas, Offset origin, double width, double wave) {
  // 7:4 overall with three equal bands. The cloth center follows the same
  // cubic as the stripes, and the emblem spans one quarter of the flag height.
  final height = width * 4 / 7;
  final stripe = height / 3;
  const green = Color(0xFF239F40);
  const white = Color(0xFFFFFCF6);
  const red = Color(0xFFDA0000);
  final paint = Paint();

  canvas.save();
  canvas.translate(origin.dx, origin.dy);
  final bend = height * .21;
  final tug = height * wave;
  final tip = height * -.13;
  for (final (index, color) in [green, white, red].indexed) {
    final y = index * stripe;
    canvas.drawPath(
      Path()
        ..moveTo(0, y)
        ..cubicTo(width / 3, y - bend, width * 2 / 3, y + tug, width, y + tip)
        ..lineTo(width, y + tip + stripe)
        ..cubicTo(
          width * 2 / 3,
          y + tug + stripe,
          width / 3,
          y - bend + stripe,
          0,
          y + stripe,
        )
        ..close(),
      paint..color = color,
    );
  }
  final clothCenter = height / 2 + (-3 * bend + 3 * tug + tip) / 8;
  canvas.translate(width / 2, clothCenter);
  canvas.scale(height / 8);
  canvas.drawPath(_emblemHalf, paint..color = red);
  canvas.scale(-1, 1);
  canvas.drawPath(_emblemHalf, paint);
  canvas.restore();
}
