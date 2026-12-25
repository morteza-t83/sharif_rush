import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../track/track_projection.dart';

class RunningCharacter extends Component {
  RunningCharacter({
    required this.projection,
    required this.shirtColor,
    required this.depth,
    super.priority,
  });

  final TrackProjection projection;
  final Color shirtColor;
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
    final shadow = Paint()..color = const Color(0x550D2130);
    final trousers = Paint()
      ..color = const Color(0xFF243447)
      ..strokeWidth = .12
      ..strokeCap = StrokeCap.round;
    final shirt = Paint()..color = shirtColor;
    final hair = Paint()..color = const Color(0xFF332823);
    final skin = Paint()..color = const Color(0xFFDAA477);

    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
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
    canvas.restore();
  }
}

class Runner extends RunningCharacter {
  Runner({required super.projection, required this.laneChangeSeconds})
    : super(shirtColor: const Color(0xFF007A72), depth: 0, priority: 1);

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
