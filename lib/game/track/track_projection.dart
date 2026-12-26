import 'dart:math' as math;
import 'dart:ui';

typedef TrackPoint = ({Offset position, double scale});

class TrackProjection {
  static const nearDepth = -8.0;
  static const farDepth = 145.0;
  static const fullOpacityDepth = 78.0;

  double _obstaclePreviewExtension = 0;

  double get obstacleFullDepth => fullOpacityDepth + _obstaclePreviewExtension;
  double get obstacleFarDepth => farDepth + _obstaclePreviewExtension;

  void updateObstaclePreview(double speedProgress) {
    _obstaclePreviewExtension =
        52 * ((speedProgress - .25) / .75).clamp(0.0, 1.0);
  }

  double distantOpacity(double depth) => _distanceFade(depth, fullOpacityDepth);

  double obstacleOpacity(double depth) =>
      _distanceFade(depth, obstacleFullDepth);

  double _distanceFade(double depth, double fullDepth) =>
      (1 - (depth - fullDepth) / (farDepth - fullOpacityDepth)).clamp(0, 1);

  Size viewport = Size.zero;

  Offset get vanishingPoint =>
      Offset(viewport.width / 2, viewport.height * .40);

  void renderObject(
    Canvas canvas, {
    required double lane,
    required double depth,
    required Rect bounds,
    double scale = 1,
    double? opacity,
    required void Function(Canvas) draw,
  }) {
    final visibleOpacity = opacity ?? distantOpacity(depth);
    if (visibleOpacity <= 0) return;
    final point = project(lane, depth);
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale * scale);
    if (visibleOpacity < 1) {
      canvas.saveLayer(
        bounds,
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: visibleOpacity),
      );
    }
    draw(canvas);
    if (visibleOpacity < 1) canvas.restore();
    canvas.restore();
  }

  TrackPoint project(double lane, double depth) {
    final perspective = 20 / (20 + math.max(nearDepth, depth));
    final width = math.min(viewport.width, viewport.height * .68);
    return (
      position:
          vanishingPoint +
          Offset(lane * width * .205, viewport.height * .36) * perspective,
      scale: width * .181 * perspective,
    );
  }
}
