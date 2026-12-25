import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';

class CampusCourse extends Component {
  CampusCourse(this.projection);

  static const _stripeSpacing = 4.0;
  static const _treeSpacing = 18.0;

  final TrackProjection projection;
  final Paint _paint = Paint();
  double distance = 0;

  @override
  void render(Canvas canvas) {
    final size = projection.viewport;
    if (size.isEmpty) return;
    final horizon = projection.vanishingPoint;
    final sky = Rect.fromLTRB(0, 0, size.width, horizon.dy);
    canvas.drawRect(
      sky,
      _paint
        ..shader = Gradient.linear(Offset.zero, Offset(0, horizon.dy), const [
          Color(0xFF75B9CC),
          Color(0xFFFFE6B7),
        ]),
    );
    _paint.shader = null;

    final unit = projection.project(0, 0).scale;
    canvas.drawCircle(
      Offset(size.width * .78, horizon.dy * .54),
      unit * .55,
      _paint..color = const Color(0xFFFFEFBB),
    );
    _ridge(canvas, horizon, unit, .26, const Color(0xFF82A7B4));
    _ridge(canvas, horizon, unit, .74, const Color(0xFF598D9A));

    canvas.drawRect(
      Rect.fromLTRB(0, horizon.dy, size.width, size.height),
      _paint..color = const Color(0xFF75A485),
    );

    _drawCampus(canvas, horizon, unit);
    _surface(canvas, -1.78, 1.78, const Color(0xFFDEAD83));
    _surface(canvas, -1.56, 1.56, const Color(0xFFFFDFB1));
    _surface(canvas, -1.46, 1.46, const Color(0xFF465B68));

    // The dash widths, curbs and tree roots share the object's projection.
    for (
      var depth = 88 - distance % _stripeSpacing;
      depth >= TrackProjection.nearDepth;
      depth -= _stripeSpacing
    ) {
      for (final divider in [-.5, .5]) {
        final near = projection.project(divider, depth);
        final far = projection.project(divider, depth + 1.55);
        canvas.drawLine(
          near.position,
          far.position,
          _paint
            ..strokeWidth = near.scale * .038
            ..color = const Color(0xC8FFF1D1),
        );
      }
    }

    for (
      var depth = 90 - distance % _treeSpacing;
      depth >= TrackProjection.nearDepth;
      depth -= _treeSpacing
    ) {
      _drawTree(canvas, projection.project(-2.01, depth));
      _drawTree(canvas, projection.project(2.12, depth + 4));
      _drawLamp(canvas, projection.project(1.84, depth));
    }
  }

  void _ridge(
    Canvas canvas,
    Offset horizon,
    double unit,
    double rate,
    Color color,
  ) {
    final period = unit * 7;
    final shift = (distance * unit * rate / 70) % period;
    final path = Path()..moveTo(-shift, horizon.dy);
    for (
      var x = -shift - period;
      x < projection.viewport.width + period;
      x += period
    ) {
      path
        ..lineTo(x, horizon.dy - unit * .25)
        ..lineTo(x + unit * 1.7, horizon.dy - unit * (1.14 + rate))
        ..lineTo(x + unit * 2.45, horizon.dy - unit * .98)
        ..lineTo(x + unit * 3.6, horizon.dy - unit * 1.36)
        ..lineTo(x + unit * 5.2, horizon.dy - unit * .30);
    }
    path
      ..lineTo(projection.viewport.width + period, horizon.dy)
      ..close();
    canvas.drawPath(path, _paint..color = color);
  }

  void _surface(Canvas canvas, double left, double right, Color color) {
    final nearLeft = projection
        .project(left, TrackProjection.nearDepth)
        .position;
    final nearRight = projection
        .project(right, TrackProjection.nearDepth)
        .position;
    final horizon = projection.vanishingPoint;
    canvas.drawPath(
      Path()
        ..moveTo(horizon.dx, horizon.dy)
        ..lineTo(nearLeft.dx, nearLeft.dy)
        ..lineTo(nearRight.dx, nearRight.dy)
        ..close(),
      _paint..color = color,
    );
  }

  void _drawCampus(Canvas canvas, Offset horizon, double unit) {
    canvas.save();
    canvas.translate(horizon.dx, horizon.dy);
    canvas.scale(unit);

    void block(Rect rect, Color color) =>
        canvas.drawRect(rect, _paint..color = color);

    // Terracotta faculty wings frame the central campus entrance.
    block(const Rect.fromLTRB(-3.1, -1.27, 3.1, .02), const Color(0xFF985D51));
    block(
      const Rect.fromLTRB(-3.08, -1.28, 3.08, -.12),
      const Color(0xFFD58D70),
    );
    block(
      const Rect.fromLTRB(-3.17, -1.32, 3.17, -1.20),
      const Color(0xFFF9C49C),
    );
    for (var bay = -6; bay <= 6; bay++) {
      final x = bay * .45;
      for (final y in [-.90, -.45]) {
        block(
          Rect.fromCenter(center: Offset(x, y), width: .25, height: .25),
          const Color(0xFF3D6776),
        );
        block(
          Rect.fromCenter(center: Offset(x, y - .09), width: .25, height: .04),
          const Color(0xFF8FBDCA),
        );
      }
    }

    block(const Rect.fromLTRB(-.89, -1.43, .89, .04), const Color(0xFFF6CD9D));
    canvas.drawPath(
      Path()
        ..moveTo(-.63, .04)
        ..lineTo(-.63, -.65)
        ..quadraticBezierTo(-.63, -1.04, 0, -1.04)
        ..quadraticBezierTo(.63, -1.04, .63, -.65)
        ..lineTo(.63, .04)
        ..close(),
      _paint..color = const Color(0xFF385563),
    );
    block(
      const Rect.fromLTRB(-.83, -1.43, .83, -1.09),
      const Color(0xFF206765),
    );
    canvas.translate(-.83, -1.42);
    canvas.scale(.01);
    canvas.drawParagraph(_campusSign, Offset.zero);
    canvas.restore();
  }

  late final Paragraph _campusSign =
      (ParagraphBuilder(
              ParagraphStyle(
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
              ),
            )
            ..pushStyle(
              TextStyle(
                color: const Color(0xFFFFF1D4),
                fontFamily: 'Vazirmatn',
                fontSize: 19,
              ),
            )
            ..addText('دانشگاه صنعتی شریف'))
          .build()
        ..layout(const ParagraphConstraints(width: 166));

  void _drawTree(Canvas canvas, TrackPoint point) {
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
    canvas.drawOval(
      const Rect.fromLTRB(-.58, -.12, .58, .12),
      _paint..color = const Color(0x48314A4C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-.095, -1, .095, 0),
        const Radius.circular(.055),
      ),
      _paint..color = const Color(0xFF805744),
    );
    canvas.drawCircle(
      const Offset(0, -1.19),
      .55,
      _paint..color = const Color(0xFF28735F),
    );
    canvas.drawCircle(
      const Offset(-.22, -1.38),
      .39,
      _paint..color = const Color(0xFF4D9970),
    );
    canvas.drawCircle(
      const Offset(.16, -1.57),
      .30,
      _paint..color = const Color(0xFF69A679),
    );
    canvas.restore();
  }

  void _drawLamp(Canvas canvas, TrackPoint point) {
    final foot = point.position;
    final top = foot.translate(0, -point.scale * 1.3);
    canvas.drawLine(
      foot,
      top,
      _paint
        ..color = const Color(0xFF344D59)
        ..strokeWidth = point.scale * .058,
    );
    canvas.drawCircle(
      top,
      point.scale * .115,
      _paint..color = const Color(0xFFFFE7A8),
    );
  }
}
