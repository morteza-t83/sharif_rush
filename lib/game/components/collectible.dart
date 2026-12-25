import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../track/track_projection.dart';
import '../track/track_section.dart';

class Collectible extends Component with HasGameReference<FlameGame> {
  Collectible(this.placement, this._projection, {required super.priority});

  final CollectiblePlacement placement;
  final TrackProjection _projection;
  double runnerDistance = 0;
  double attractionProgress = 0;
  double targetLane = 0;
  double _hoverPhase = 0;
  Sprite? _sprite;

  int get coinValue => placement.definition?.coinValue ?? 0;

  @override
  Future<void> onLoad() async {
    final asset = placement.definition?.sprite;
    if (asset != null) {
      _sprite = await game.loadSprite(asset.substring('assets/images/'.length));
    }
  }

  @override
  void update(double dt) {
    _hoverPhase = (_hoverPhase + dt * 6) % (2 * math.pi);
  }

  @override
  void render(Canvas canvas) {
    final center = placement.hitbox.center;
    final point = _projection.project(
      lerpDouble(center.dx, targetLane, attractionProgress)!,
      (center.dy - runnerDistance) * (1 - attractionProgress),
    );
    final paint = Paint()..color = const Color(0x550D2130);
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale * (1 - .24 * attractionProgress));
    canvas.drawOval(const Rect.fromLTRB(-.24, -.06, .24, .06), paint);
    canvas.translate(0, -.34 + math.sin(_hoverPhase + center.dy) * .046);
    if (placement.powerUp case final kind?) {
      _drawPowerUp(canvas, kind, paint);
    } else {
      _sprite?.render(canvas, size: Vector2.all(.68), anchor: Anchor.center);
    }
    canvas.restore();
  }

  void _drawPowerUp(Canvas canvas, PowerUpKind kind, Paint paint) {
    const ink = Color(0xFF203141);
    final color = kind == PowerUpKind.shield
        ? const Color(0xFF79DCFF)
        : const Color(0xFFFF8FAB);
    canvas.drawCircle(
      Offset.zero,
      .32,
      paint..color = color.withValues(alpha: .36),
    );
    canvas.drawCircle(Offset.zero, .28, paint..color = ink);
    canvas.drawCircle(Offset.zero, .247, paint..color = color);
    switch (kind) {
      case PowerUpKind.shield:
        final shield = Path()
          ..moveTo(0, -.166)
          ..lineTo(.14, -.115)
          ..quadraticBezierTo(.146, .07, 0, .165)
          ..quadraticBezierTo(-.146, .07, -.14, -.115)
          ..close();
        canvas.drawPath(shield, paint..color = ink);
        canvas.drawPath(
          Path()
            ..moveTo(0, -.115)
            ..lineTo(.09, -.081)
            ..quadraticBezierTo(.09, .04, 0, .10)
            ..close(),
          paint..color = const Color(0xFFF0FDFF),
        );
      case PowerUpKind.magnet:
        canvas.drawPath(
          Path()
            ..moveTo(-.116, -.135)
            ..lineTo(-.116, .029)
            ..cubicTo(-.116, .174, .116, .174, .116, .029)
            ..lineTo(.116, -.135),
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = .060
            ..color = ink,
        );
        paint.style = PaintingStyle.fill;
        for (final x in [-.116, .116]) {
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(x, -.115),
              width: .061,
              height: .046,
            ),
            paint..color = const Color(0xFFFFF1D2),
          );
        }
    }
  }
}
