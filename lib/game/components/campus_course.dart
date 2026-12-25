import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';

class CampusCourse extends Component {
  CampusCourse(this.projection);

  final TrackProjection projection;
  final Paint _paint = Paint();
  double distance = 0;

  static const _stripeSpacing = 4.0;
  static const _treeSpacing = 16.0;

  @override
  void render(Canvas canvas) {
    final size = projection.viewport;
    final horizon = projection.vanishingPoint;
    canvas.drawRect(
      Offset.zero & size,
      _paint..color = const Color(0xFFCEEAE9),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, horizon.dy, size.width, size.height),
      _paint..color = const Color(0xFF9CB78A),
    );
    _drawCampus(canvas, horizon);

    final road = Path()..moveTo(horizon.dx, horizon.dy);
    for (final edge in [-1.5, 1.5]) {
      final near = projection.project(edge, TrackProjection.nearDepth).position;
      road.lineTo(near.dx, near.dy);
    }
    canvas.drawPath(road..close(), _paint..color = const Color(0xFF445763));

    final stripeDepth = 88 - distance % _stripeSpacing;
    for (
      var depth = stripeDepth;
      depth >= TrackProjection.nearDepth;
      depth -= _stripeSpacing
    ) {
      for (final divider in [-.5, .5]) {
        final near = projection.project(divider, depth);
        final far = projection.project(divider, depth + 1.6);
        canvas.drawLine(
          near.position,
          far.position,
          _paint
            ..color = const Color(0xFFF9E5BB)
            ..strokeWidth = near.scale * .044,
        );
      }
    }

    final treeDepth = 88 - distance % _treeSpacing;
    for (
      var depth = treeDepth;
      depth >= TrackProjection.nearDepth;
      depth -= _treeSpacing
    ) {
      for (final side in [-2.0, 2.0]) {
        _drawTree(canvas, projection.project(side, depth));
      }
    }
  }

  void _drawCampus(Canvas canvas, Offset horizon) {
    // Brick wings and a central entrance suggest a campus at the vanishing point.
    final width = projection.project(0, 0).scale * 2.4;
    final height = width * .26;
    canvas.drawRect(
      Rect.fromCenter(
        center: horizon.translate(0, -height / 2),
        width: width,
        height: height,
      ),
      _paint..color = const Color(0xFFBE8468),
    );
    for (var bay = -3; bay <= 3; bay++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: horizon.translate(bay * width / 8, -height * .55),
          width: width / 13,
          height: height * .38,
        ),
        _paint..color = const Color(0xFF637C83),
      );
    }
    final entrance = Rect.fromCenter(
      center: horizon.translate(0, -height * .46),
      width: width * .20,
      height: height * .92,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        entrance,
        topLeft: Radius.circular(width * .06),
        topRight: Radius.circular(width * .06),
      ),
      _paint..color = const Color(0xFF3B6268),
    );
  }

  void _drawTree(Canvas canvas, TrackPoint point) {
    final origin = point.position;
    final scale = point.scale;
    canvas.drawLine(
      origin,
      origin.translate(0, -scale * .95),
      _paint
        ..strokeWidth = scale * .11
        ..color = const Color(0xFF785E49),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: origin.translate(0, -scale),
        width: scale * .8,
        height: scale * 1.1,
      ),
      _paint..color = const Color(0xFF42775C),
    );
  }
}
