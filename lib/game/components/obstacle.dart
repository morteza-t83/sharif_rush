import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';
import '../track/track_section.dart';

class Obstacle extends Component {
  Obstacle(this.placement, this._projection, {required super.priority});

  final ObstaclePlacement placement;
  final TrackProjection _projection;
  double runnerDistance = 0;
  bool hasResolvedImpact = false;

  @override
  void render(Canvas canvas) {
    final center = placement.hitbox.center;
    final point = _projection.project(center.dx, center.dy - runnerDistance);
    final paint = Paint();
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
    canvas.drawOval(
      const Rect.fromLTRB(-.42, -.1, .42, .1),
      paint..color = const Color(0x550D2130),
    );
    switch (placement.kind) {
      case ObstacleKind.trafficCone:
        final cone = Path()
          ..moveTo(-.32, 0)
          ..lineTo(-.06, -.69)
          ..lineTo(.06, -.69)
          ..lineTo(.32, 0)
          ..close();
        canvas.drawPath(cone, paint..color = const Color(0xFFF08739));
        canvas.drawRect(
          const Rect.fromLTRB(-.16, -.35, .16, -.26),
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
          paint..color = const Color(0xFF285940),
        );
      case ObstacleKind.deliveryCrate:
        canvas.drawRect(
          const Rect.fromLTRB(-.42, -.52, .42, 0),
          paint..color = const Color(0xFFB88A5C),
        );
        canvas.drawRect(
          const Rect.fromLTRB(-.07, -.52, .07, 0),
          paint..color = const Color(0xFFE0B787),
        );
    }
    canvas.restore();
  }
}
