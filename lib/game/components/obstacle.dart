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
    final center = placement.hitbox.center;
    _projection.renderObject(
      canvas,
      lane: center.dx,
      depth: center.dy - _runnerDistance(),
      bounds: const Rect.fromLTRB(-.5, -.8, .5, .15),
      draw: _drawObstacle,
    );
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
    }
  }
}
