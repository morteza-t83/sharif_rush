import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';
import '../track/track_section.dart';
import 'campus_architecture.dart';

class CampusCourse extends Component {
  CampusCourse(this.projection, this.sections, this.collectibles);

  static const _stripeSpacing = 4.0;
  static const _campusLoop = 348.0;
  static const _landmarkPositions = [14.0, 65.0, 123.0, 176.0, 232.0, 290.0];
  static const _plantingLoop = 68.0;

  final TrackProjection projection;
  final Iterable<TrackSection> sections;
  final Iterable<CollectiblePlacement> collectibles;
  final Paint _paint = Paint();
  final _architecture = CampusArchitecture();
  double distance = 0;
  double time = 0;

  @override
  void render(Canvas canvas) {
    final size = projection.viewport;
    if (size.isEmpty) return;
    final horizon = projection.vanishingPoint;
    final sky = Rect.fromLTRB(0, 0, size.width, horizon.dy);
    canvas.drawRect(
      sky,
      _paint
        ..color = const Color(0xFFFFFFFF)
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

    canvas.save();
    canvas.translate(horizon.dx, horizon.dy);
    canvas.scale(unit * .66);
    _architecture.drawGate(canvas, time);
    canvas.restore();
    _surface(canvas, -1.78, 1.78, const Color(0xFFDEAD83));
    _surface(canvas, -1.56, 1.56, const Color(0xFFFFDFB1));
    _surface(canvas, -1.46, 1.46, const Color(0xFF465B68));

    // The dash widths, curbs and tree roots share the object's projection.
    for (
      var depth = TrackProjection.farDepth - distance % _stripeSpacing;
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
            ..color = const Color(0xFFFFF1D1)
                .withValues(alpha: .78 * projection.distantOpacity(depth)),
        );
      }
    }

    _drawRowMarkings(canvas);
    _drawRoadside(canvas);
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

  void _drawRowMarkings(Canvas canvas) {
    for (final section in sections) {
      if (section.obstacles.length < 2) continue;
      final front = section.obstacles.first.hitbox.top - distance;
      if (front < TrackProjection.nearDepth) continue;
      final width = projection.project(0, front).scale;
      // The physical row reads as one marking, with an open route highlighted.
      canvas.drawLine(
        projection.project(-1.44, front).position,
        projection.project(1.44, front).position,
        _paint
          ..color = const Color(0xFF687777)
              .withValues(alpha: projection.distantOpacity(front))
          ..strokeWidth = width * .074,
      );
      for (final obstacle in section.obstacles) {
        final lane = obstacle.hitbox.center.dx;
        canvas.drawLine(
          projection.project(lane - .42, front).position,
          projection.project(lane + .42, front).position,
          _paint
            ..color = const Color(0xFFC9925C)
                .withValues(alpha: projection.distantOpacity(front))
            ..strokeWidth = width * .052,
        );
      }
    }
    for (final item in collectibles) {
      final anchor = item.trailFrom;
      if (anchor == null) continue;
      final center = item.hitbox.center;
      final depth = center.dy - distance;
      final opacity = projection.distantOpacity(depth);
      if (depth < TrackProjection.nearDepth || opacity <= 0) continue;
      final start = projection.project(center.dx, anchor - distance);
      final end = projection.project(center.dx, depth);
      canvas.drawLine(
        start.position,
        end.position,
        _paint
          ..color = const Color(0xFFEAC393).withValues(alpha: opacity)
          ..strokeWidth = end.scale * .073,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: end.position,
          width: end.scale * .34,
          height: end.scale * .077,
        ),
        _paint,
      );
    }
  }

  void _drawRoadside(Canvas canvas) {
    final props =
        <
          ({
            double depth,
            double lane,
            CampusLandmark? building,
            bool lamp,
            String? sign,
            bool shrub,
          })
        >[];
    double relativeDepth(double position, double loop) =>
        (position - distance - TrackProjection.nearDepth) % loop +
        TrackProjection.nearDepth;

    for (final (index, building) in CampusLandmark.values.indexed) {
      final depth = relativeDepth(_landmarkPositions[index], _campusLoop);
      if (depth >= TrackProjection.farDepth) continue;
      props.add((
        depth: depth,
        lane: building.side * 3.80,
        building: building,
        lamp: false,
        sign: null,
        shrub: false,
      ));
    }

    // Groves and smaller plant beds alternate with open lawns.
    for (final (lane, offset, lamp, shrub) in const [
      (-2.12, 3.0, false, false),
      (-2.89, 8.0, false, false),
      (2.12, 13.0, false, false),
      (2.80, 18.0, false, true),
      (-3.82, 21.0, false, true),
      (2.21, 29.0, false, false),
      (3.08, 34.0, false, false),
      (-2.35, 38.0, false, true),
      (-2.37, 46.0, false, false),
      (3.27, 49.0, false, true),
      (-3.34, 52.0, false, false),
      (2.29, 59.0, false, false),
      (-2.21, 63.0, false, true),
      (1.84, 11.0, true, false),
      (-1.84, 43.0, true, false),
    ]) {
      for (
        var depth = relativeDepth(offset, _plantingLoop);
        depth < 110;
        depth += _plantingLoop
      ) {
        props.add((
          depth: depth,
          lane: lane,
          building: null,
          lamp: lamp,
          sign: null,
          shrub: shrub,
        ));
      }
    }

    // Wayfinding has its own stops between landmarks, away from their facades.
    const directions = [
      ('کتابخانهٔ مرکزی', -1, 38.0),
      ('دانشکدهٔ فیزیک', -1, 93.0),
      ('شریف‌پلاس', 1, 150.0),
      ('مسجد دانشگاه', -1, 204.0),
      ('تالارهای درس', 1, 266.0),
      ('سالن ورزش', 1, 322.0),
    ];
    for (final (label, side, offset) in directions) {
      final depth = relativeDepth(offset, _campusLoop);
      if (depth >= TrackProjection.farDepth) continue;
      props.add((
        depth: depth,
        lane: side * 2.23,
        building: null,
        lamp: false,
        sign: label,
        shrub: false,
      ));
    }
    // Draw by ground contact, so nearby props cover distant facades and vice versa.
    props.sort((a, b) => b.depth.compareTo(a.depth));
    for (final prop in props) {
      final point = projection.project(prop.lane, prop.depth);
      if (prop.building != null || prop.sign != null) {
        final opacity = projection.distantOpacity(prop.depth);
        canvas.save();
        canvas.translate(point.position.dx, point.position.dy);
        canvas.scale(point.scale * (prop.building == null ? 1.05 : 1.16));
        if (opacity < 1) {
          canvas.saveLayer(
            const Rect.fromLTRB(-2, -3.1, 2, .2),
            Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: opacity),
          );
        }
        if (prop.building case final building?) {
          _architecture.drawBuilding(canvas, building);
        } else {
          _architecture.drawDirection(
            canvas,
            prop.sign!,
            prop.lane.sign.toInt(),
          );
        }
        if (opacity < 1) canvas.restore();
        canvas.restore();
      } else if (prop.shrub) {
        _drawShrubs(canvas, point);
      } else if (prop.lamp) {
        _drawLamp(canvas, point);
      } else {
        _drawTree(canvas, point);
      }
    }
  }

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

  void _drawShrubs(Canvas canvas, TrackPoint point) {
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
    canvas.drawOval(
      const Rect.fromLTRB(-.75, -.15, .75, .13),
      _paint..color = const Color(0xFF61906B),
    );
    for (final (x, y, radius) in const [
      (-.39, -.13, .22),
      (-.12, -.22, .29),
      (.22, -.16, .24),
      (.44, -.10, .17),
    ]) {
      canvas.drawCircle(
        Offset(x, y),
        radius,
        _paint..color = const Color(0xFF3D835F),
      );
      canvas.drawCircle(
        Offset(x - radius * .22, y - radius * .24),
        radius * .65,
        _paint..color = const Color(0xFF70A875),
      );
    }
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
