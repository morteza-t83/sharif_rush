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
  Sprite? _sprite;

  int get coinValue => placement.definition?.coinValue ?? 0;

  @override
  Future<void> onLoad() async {
    final asset = placement.definition?.sprite;
    if (asset != null && asset != 'assets/images/placeholder.png') {
      _sprite = await game.loadSprite(asset.substring('assets/images/'.length));
    }
  }

  @override
  void render(Canvas canvas) {
    final center = placement.hitbox.center;
    final point = _projection.project(
      lerpDouble(center.dx, targetLane, attractionProgress)!,
      (center.dy - runnerDistance) * (1 - attractionProgress),
    );
    final color = switch (placement.powerUp) {
      PowerUpKind.shield => const Color(0xFF61CBFF),
      PowerUpKind.magnet => const Color(0xFFFF6884),
      null => switch (placement.definition?.id) {
        'lecture-notes' => const Color(0xFFFFD16C),
        'book' => const Color(0xFF8EE6C6),
        'coffee' => const Color(0xFFFFA276),
        'mobile-phone' => const Color(0xFF9CD9FF),
        'laptop' => const Color(0xFFC9BAFF),
        'student-id' => const Color(0xFFFF9DC4),
        _ => const Color(0xFFFFD16C),
      },
    };
    final paint = Paint()..color = const Color(0x550D2130);
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale);
    canvas.drawOval(const Rect.fromLTRB(-.24, -.06, .24, .06), paint);
    const badge = Offset(0, -.33);
    final sprite = _sprite;
    if (sprite == null) {
      canvas.drawCircle(badge, .25, paint..color = const Color(0xFF243447));
      canvas.drawCircle(badge, .20, paint..color = color);
      canvas.drawCircle(
        badge + const Offset(-.06, -.06),
        .05,
        paint..color = const Color(0xCCFFFFFF),
      );
    } else {
      sprite.render(
        canvas,
        position: Vector2(badge.dx, badge.dy),
        size: Vector2.all(.5),
        anchor: Anchor.center,
      );
    }
    canvas.restore();
  }
}
