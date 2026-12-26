import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/game_configuration.dart';
import '../track/track_projection.dart';
import 'character_art.dart';
import 'magnet_art.dart';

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
    final cadence = appearance.role == CharacterRole.chaser ? 14.0 : 13.0;
    _stride = (_stride + dt * cadence) % (2 * math.pi);
  }

  @override
  void render(Canvas canvas) {
    final point = projection.project(lane, depth);
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(
      point.scale * (appearance.role == CharacterRole.chaser ? .82 : 1),
    );
    drawCharacter(canvas, appearance, stride: _stride);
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
  double _magnetPhase = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _magnetPhase = magnetActive ? (_magnetPhase + dt * 1.65) % 1 : 0;
  }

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
    if (shieldActive) {
      final center = point.position.translate(0, -point.scale * .53);
      final aura = Rect.fromCenter(
        center: center,
        width: point.scale * .92,
        height: point.scale * 1.24,
      );
      final paint = Paint();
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
    if (magnetActive) _drawMagneticField(canvas, point);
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

  void _drawMagneticField(Canvas canvas, TrackPoint point) {
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (final side in [-1, 1]) {
      final path = Path()
        ..moveTo(side * .91, -.32)
        ..quadraticBezierTo(side * .44, -1.32, side * .14, -1.47);
      canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = .028
          ..color = const Color(0xBFFF83AE),
      );
      final field = path.computeMetrics().first;
      for (var index = 0; index < 3; index++) {
        final phase = (_magnetPhase + index / 3) % 1;
        final particle = field.getTangentForOffset(field.length * phase)!;
        canvas.drawCircle(
          particle.position,
          .033 + phase * .017,
          paint
            ..style = PaintingStyle.fill
            ..color = const Color(0xFFFFD1E2),
        );
      }
    }
    canvas.translate(0, -1.43 + math.sin(_magnetPhase * math.pi * 2) * .023);
    canvas.drawCircle(
      Offset.zero,
      .244,
      paint..color = const Color(0xFF482E4B),
    );
    canvas.scale(.88);
    drawMagnet(canvas);
    canvas.restore();
  }
}
