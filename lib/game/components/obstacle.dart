import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';
import '../track/track_section.dart';

class Obstacle extends Component {
  Obstacle(
    this.placement,
    this._projection,
    this._runnerDistance, {
    required super.priority,
  });

  final ObstaclePlacement placement;
  final TrackProjection _projection;
  final double Function() _runnerDistance;
  bool hasResolvedImpact = false;

  @override
  void render(Canvas canvas) {
    final hitbox = placement.hitbox;
    final center = hitbox.center;
    final runnerDistance = _runnerDistance();
    final depth = center.dy - runnerDistance;
    final opacity = _projection.obstacleOpacity(depth);
    if (opacity <= 0) return;
    if (placement.kind == ObstacleKind.campusBarrier) {
      _drawBarrier(canvas, hitbox, runnerDistance, opacity);
      return;
    }
    _projection.renderObject(
      canvas,
      lane: center.dx,
      depth: depth,
      opacity: opacity,
      bounds: const Rect.fromLTRB(-.5, -.8, .5, .15),
      draw: _drawObstacle,
    );
  }

  void _drawBarrier(
    Canvas canvas,
    Rect hitbox,
    double runnerDistance,
    double opacity,
  ) {
    final farDepth = hitbox.top - runnerDistance;
    final nearDepth = hitbox.bottom - runnerDistance;
    final farLeft = _projection.project(hitbox.left, farDepth);
    final farRight = _projection.project(hitbox.right, farDepth);
    final nearLeft = _projection.project(hitbox.left, nearDepth);
    final nearRight = _projection.project(hitbox.right, nearDepth);
    Offset top(TrackPoint point) =>
        point.position.translate(0, -.40 * point.scale);
    final paint = Paint();
    void face(List<Offset> corners, Color color) {
      canvas.drawPath(
        Path()..addPolygon(corners, true),
        paint..color = color.withValues(alpha: opacity),
      );
    }

    face([
      farLeft.position,
      nearLeft.position,
      top(nearLeft),
      top(farLeft),
    ], const Color(0xFFAB532B));
    face([
      farRight.position,
      nearRight.position,
      top(nearRight),
      top(farRight),
    ], const Color(0xFFC36834));
    face([
      top(farLeft),
      top(farRight),
      top(nearRight),
      top(nearLeft),
    ], const Color(0xFFFFB15D));
    face([
      nearLeft.position,
      nearRight.position,
      top(nearRight),
      top(nearLeft),
    ], const Color(0xFFEF8F44));
    for (final (from, to) in [(.15, .29), (.59, .73)]) {
      face([
        Offset.lerp(top(nearLeft), top(nearRight), from)!,
        Offset.lerp(top(nearLeft), top(nearRight), to)!,
        Offset.lerp(nearLeft.position, nearRight.position, to + .12)!,
        Offset.lerp(nearLeft.position, nearRight.position, from + .12)!,
      ], const Color(0xFFF9E5BB));
    }
  }

  void _drawObstacle(Canvas canvas) {
    final paint = Paint();
    canvas.drawOval(
      const Rect.fromLTRB(-.42, -.1, .42, .1),
      paint..color = const Color(0x550D2130),
    );
    switch (placement.kind) {
      case ObstacleKind.trafficCone:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(-.41, -.085, .41, .02),
            const Radius.circular(.035),
          ),
          paint..color = const Color(0xFF203141),
        );
        final cone = Path()
          ..moveTo(-.32, 0)
          ..lineTo(-.06, -.69)
          ..lineTo(.06, -.69)
          ..lineTo(.32, 0)
          ..close();
        canvas.drawPath(cone, paint..color = const Color(0xFFF08739));
        canvas.drawPath(
          Path()
            ..moveTo(-.18, -.35)
            ..lineTo(.18, -.35)
            ..lineTo(.219, -.25)
            ..lineTo(-.219, -.25)
            ..close(),
          paint..color = const Color(0xFFFFEFCE),
        );
      case ObstacleKind.recyclingBin:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(-.34, -.66, .34, 0),
            const Radius.circular(.06),
          ),
          paint..color = const Color(0xFF387E55),
        );
        canvas.drawRect(
          const Rect.fromLTRB(-.38, -.74, .38, -.63),
          paint..color = const Color(0xFF203141),
        );
        canvas.drawCircle(
          const Offset(0, -.37),
          .12,
          paint..color = const Color(0xFFD8F4C9),
        );
        canvas.drawArc(
          const Rect.fromLTRB(-.065, -.435, .065, -.305),
          -.5,
          5,
          false,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = .025
            ..color = const Color(0xFF28735F),
        );
        paint.style = PaintingStyle.fill;
      case ObstacleKind.deliveryCrate:
        canvas.drawRect(
          const Rect.fromLTRB(-.42, -.52, .42, 0),
          paint..color = const Color(0xFF9E6347),
        );
        canvas.drawRect(
          const Rect.fromLTRB(-.39, -.49, .39, -.04),
          paint..color = const Color(0xFFDBA16B),
        );
        canvas.drawLine(
          const Offset(-.35, -.26),
          const Offset(.35, -.26),
          paint
            ..strokeWidth = .026
            ..color = const Color(0xFFB67A51),
        );
        canvas.drawRect(
          const Rect.fromLTRB(-.07, -.52, .07, 0),
          paint..color = const Color(0xFFE0B787),
        );
      case ObstacleKind.campusBarrier:
        return;
    }
  }
}
