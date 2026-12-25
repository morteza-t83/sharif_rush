import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';
import 'character_art.dart';

class RunningCharacter extends Component {
  RunningCharacter({
    required this.projection,
    required this.shirtColor,
    required this.depth,
    super.priority,
  });

  final TrackProjection projection;
  Color shirtColor;
  final double depth;
  double lane = 0;
  double _stride = 0;

  @override
  void update(double dt) {
    _stride = (_stride + dt * 13) % (2 * math.pi);
  }

  @override
  void render(Canvas canvas) {
    final point = projection.project(lane, depth);
    final step = math.sin(_stride) * .10;
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
    drawCharacter(canvas, shirtColor, step: step);
    canvas.restore();
  }
}

class Runner extends RunningCharacter {
  Runner({
    required super.projection,
    required super.shirtColor,
    required this.laneChangeSeconds,
  }) : super(depth: 0, priority: 1);

  final double laneChangeSeconds;
  int _targetLane = 0;
  bool blinkHidden = false;
  double collectionFlash = 0;

  void steer(int direction) {
    _targetLane = (_targetLane + direction).clamp(-1, 1);
  }

  double laneAfter(double dt) {
    final step = dt / laneChangeSeconds;
    if ((_targetLane - lane).abs() <= step + 1e-12) {
      return _targetLane.toDouble();
    }
    return _targetLane.clamp(lane - step, lane + step).toDouble();
  }

  void advanceLaterally(double dt) => lane = laneAfter(dt);

  @override
  void render(Canvas canvas) {
    if (!blinkHidden) super.render(canvas);
    if (collectionFlash <= 0) return;
    final point = projection.project(lane, depth);
    final paint = Paint()
      ..color = const Color(0xFFFFCC52).withValues(alpha: collectionFlash)
      ..style = PaintingStyle.stroke
      ..strokeWidth = point.scale * .05;
    canvas.drawOval(
      Rect.fromCenter(
        center: point.position,
        width: point.scale * (1.3 - collectionFlash * .55),
        height: point.scale * .25,
      ),
      paint,
    );
  }
}
