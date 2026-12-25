import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/game_configuration.dart';
import '../track/track_projection.dart';
import 'character_art.dart';

class RunningCharacter extends Component {
  RunningCharacter({
    required this.projection,
    required this.appearance,
    required this.depth,
    super.priority,
  });

  final TrackProjection projection;
  CharacterDefinition appearance;
  double depth;
  double lane = 0;
  double _stride = 0;

  @override
  void update(double dt) {
    _stride = (_stride + dt * 13) % (2 * math.pi);
  }

  @override
  void render(Canvas canvas) {
    final point = projection.project(lane, depth);
    final step =
        math.sin(_stride) *
        (appearance.role == CharacterRole.runner ? .125 : .085);
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(
      point.scale * (appearance.role == CharacterRole.chaser ? .82 : 1),
    );
    drawCharacter(canvas, appearance, step: step);
    canvas.restore();
  }
}

class Runner extends RunningCharacter {
  Runner({
    required super.projection,
    required super.appearance,
    required this.laneChangeSeconds,
  }) : super(depth: 0, priority: 2);

  final double laneChangeSeconds;
  int _targetLane = 0;
  bool blinkHidden = false;
  double collectionFlash = 0;
  bool shieldActive = false;
  bool magnetActive = false;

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
    final point = projection.project(lane, depth);
    if (magnetActive || shieldActive) {
      final center = point.position.translate(0, -point.scale * .53);
      final aura = Rect.fromCenter(
        center: center,
        width: point.scale * .92,
        height: point.scale * 1.24,
      );
      final paint = Paint();
      if (shieldActive) {
        const color = Color(0xFF69DCFF);
        canvas.drawOval(aura, paint..color = color.withValues(alpha: .28));
        canvas.drawOval(
          aura,
          paint
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = point.scale * .043,
        );
      }
      if (magnetActive) {
        canvas.drawArc(
          aura.inflate(point.scale * .10),
          -1,
          1.3,
          false,
          paint
            ..color = const Color(0xFFFF89AC)
            ..style = PaintingStyle.stroke
            ..strokeWidth = point.scale * .052,
        );
        canvas.drawArc(
          aura.inflate(point.scale * .10),
          2.14,
          1.3,
          false,
          paint,
        );
      }
    }
    if (!blinkHidden) super.render(canvas);
    if (collectionFlash <= 0) return;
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
