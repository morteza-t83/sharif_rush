import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../track/track_projection.dart';
import '../track/track_section.dart';
import 'magnet_art.dart';

class Collectible extends Component with HasGameReference<FlameGame> {
  Collectible(
    this.placement,
    this._projection,
    this._runnerDistance, {
    Image? image,
    required super.priority,
  }) : _sprite = image == null ? null : Sprite(image);

  final CollectiblePlacement placement;
  final TrackProjection _projection;
  final double Function() _runnerDistance;
  double? attractionOrigin;
  double get depth =>
      (placement.hitbox.center.dy - (attractionOrigin ?? _runnerDistance())) *
      (1 - attractionProgress);
  double attractionProgress = 0;
  double targetLane = 0;
  double _hoverPhase = 0;
  Sprite? _sprite;

  int get coinValue => placement.definition?.coinValue ?? 0;

  @override
  FutureOr<void> onLoad() {
    final asset = placement.definition?.sprite;
    if (asset == null || _sprite != null) return null;
    return _loadSprite(asset);
  }

  Future<void> _loadSprite(String asset) async {
    _sprite = await game.loadSprite(asset.substring('assets/images/'.length));
  }

  @override
  void update(double dt) {
    _hoverPhase = (_hoverPhase + dt * 6) % (2 * math.pi);
  }

  @override
  void render(Canvas canvas) {
    final center = placement.hitbox.center;
    _projection.renderObject(
      canvas,
      lane: lerpDouble(center.dx, targetLane, attractionProgress)!,
      depth: depth,
      bounds: const Rect.fromLTRB(-.36, -.74, .36, .12),
      scale: 1 - .24 * attractionProgress,
      draw: _drawCollectible,
    );
  }

  void _drawCollectible(Canvas canvas) {
    final center = placement.hitbox.center;
    final paint = Paint()..color = const Color(0x550D2130);
    canvas.save();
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
        drawMagnet(canvas);
    }
  }
}
