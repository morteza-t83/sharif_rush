import 'dart:math' as math;
import 'dart:ui';

typedef TrackPoint = ({Offset position, double scale});

class TrackProjection {
  static const nearDepth = -8.0;
  static const farDepth = 145.0;

  double distantOpacity(double depth) =>
      (1 - (depth - 78) / (farDepth - 78)).clamp(0, 1);

  Size viewport = Size.zero;

  Offset get vanishingPoint =>
      Offset(viewport.width / 2, viewport.height * .40);

  /// Draws track art in lane/depth coordinates with a shared horizon fade.
  void renderObject(
    Canvas canvas, {
    required double lane,
    required double depth,
    required Rect bounds,
    double scale = 1,
    required void Function(Canvas) draw,
  }) {
    final opacity = distantOpacity(depth);
    if (opacity <= 0) return;
    final point = project(lane, depth);
    canvas.save();
    canvas.translate(point.position.dx, point.position.dy);
    canvas.scale(point.scale * scale);
    if (opacity < 1) {
      canvas.saveLayer(
        bounds,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: opacity),
      );
    }
    draw(canvas);
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  TrackPoint project(double lane, double depth) {
    // Depth is measured in logical meters ahead of the runner.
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
