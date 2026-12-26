import 'dart:ui';

enum CampusLandmark {
  physics('دانشکدهٔ فیزیک', -1),
  computing('مهندسی کامپیوتر', 1),
  mosque('مسجد دانشگاه', -1),
  sharifPlus('شریف‌پلاس', 1),
  avicenna('ساختمان ابن‌سینا', -1),
  lectureHalls('تالارهای درس', 1);

  const CampusLandmark(this.label, this.side);

  final String label;
  final int side;
}

/// Original illustrations based on Sharif's buildings and campus wayfinding.
class CampusArchitecture {
  static const _blue = Color(0xFF245B7B);
  static const _glass = Color(0xFF548EA3);
  static const _brick = Color(0xFFB97458);
  static const _cream = Color(0xFFF9E1BC);
  static const _shadow = Color(0xFF354D56);

  final _paint = Paint();
  late final _gateSign = _label('دانشگاه صنعتی شریف', 242, 22);
  late final _signs = {
    for (final building in CampusLandmark.values)
      building: _label(building.label, 212, 25),
  };

  final _directions = <String, Paragraph>{};

  void drawDirection(Canvas canvas, String label, int side) {
    _block(canvas, -.048, -.68, .048, .03, _shadow);
    _block(canvas, -.76, -.92, .76, -.54, _shadow);
    _block(canvas, -.719, -.88, .719, -.58, _blue);
    canvas.save();
    canvas.scale(side.toDouble(), 1);
    _shape(canvas, const [
      Offset(.47, -.755),
      Offset(.65, -.755),
      Offset(.65, -.82),
      Offset(.744, -.73),
      Offset(.65, -.64),
      Offset(.65, -.705),
      Offset(.47, -.705),
    ], _cream);
    canvas.restore();
    final paragraph = _directions.putIfAbsent(
      label,
      () => _label(label, 104, 18),
    );
    _drawLabel(canvas, paragraph, Offset(side > 0 ? -.66 : -.38, -.859));
  }

  void drawGate(Canvas canvas, double time) {
    // The pole and tricolor are behind the entrance's blue nameboard.
    const pole = 1.28;
    _block(canvas, pole - .026, -2.63, pole + .026, .03, _shadow);
    final wave = (time % 2 - 1).abs() * .11;
    const bands = [Color(0xFF279E5E), Color(0xFFFFF8E8), Color(0xFFD64349)];
    for (final (index, color) in bands.indexed) {
      final y = -2.59 + index * .145;
      final path = Path()
        ..moveTo(pole, y)
        ..cubicTo(1.59, y - .12, 1.85, y + wave, 2.22, y - .07)
        ..lineTo(2.22, y + .075)
        ..cubicTo(1.85, y + wave + .145, 1.59, y + .025, pole, y + .145)
        ..close();
      canvas.drawPath(path, _paint..color = color);
    }
    final emblem = Offset(1.76, -2.38 + wave * .36);
    for (final side in [-1, 1]) {
      canvas.drawPath(
        Path()
          ..moveTo(emblem.dx + side * .016, emblem.dy - .041)
          ..quadraticBezierTo(
            emblem.dx + side * .085,
            emblem.dy,
            emblem.dx,
            emblem.dy + .052,
          )
          ..quadraticBezierTo(
            emblem.dx + side * .047,
            emblem.dy + .003,
            emblem.dx + side * .016,
            emblem.dy - .041,
          )
          ..close(),
        _paint..color = bands.last,
      );
    }
    _block(
      canvas,
      emblem.dx - .008,
      emblem.dy - .049,
      emblem.dx + .008,
      emblem.dy + .056,
      bands.last,
    );
    // The low rectangular blue nameboard and metal entrance identify Azadi St.
    const wall = Color(0xFFAA8C73);
    _block(canvas, -2.02, -.43, -.79, .02, wall);
    _block(canvas, .79, -.43, 2.02, .02, wall);
    for (final x in [-1.52, -.98, .98, 1.52]) {
      _block(canvas, x - .09, -.84, x + .09, .04, _cream);
      _block(canvas, x + .045, -.84, x + .09, .04, const Color(0xFFBA997F));
    }
    for (var x = -1.43; x <= 1.44; x += .12) {
      if (x.abs() < .72) continue;
      _block(canvas, x, -.68, x + .035, .02, _shadow);
    }
    _block(canvas, -1.82, -1.16, 1.82, -.72, _blue);
    _block(canvas, -1.82, -1.16, 1.82, -1.10, _glass);
    _block(canvas, -1.82, -.76, 1.82, -.72, _shadow);
    _drawLabel(canvas, _gateSign, const Offset(-1.21, -1.09));
  }

  void drawBuilding(Canvas canvas, CampusLandmark building) {
    canvas.drawOval(
      const Rect.fromLTRB(-1.69, -.13, 1.69, .16),
      _paint..color = const Color(0x4A2C5254),
    );
    final halfBase = switch (building) {
      CampusLandmark.physics => 1.58,
      CampusLandmark.computing => 1.48,
      CampusLandmark.avicenna => 1.56,
      CampusLandmark.lectureHalls => 1.73,
      CampusLandmark.sharifPlus => 1.53,
      CampusLandmark.mosque => 1.49,
    };
    _block(canvas, -halfBase, -.23, halfBase, .015, _shadow);
    _block(canvas, -halfBase - .06, -.066, halfBase + .06, -.018, _cream);
    switch (building) {
      case CampusLandmark.physics:
        _physics(canvas);
      case CampusLandmark.computing:
        _computing(canvas);
      case CampusLandmark.avicenna:
        _avicenna(canvas);
      case CampusLandmark.lectureHalls:
        _lectureHalls(canvas);
      case CampusLandmark.sharifPlus:
        _sharifPlus(canvas);
      case CampusLandmark.mosque:
        _mosque(canvas);
    }
    final signTop = switch (building) {
      CampusLandmark.physics => -.60,
      CampusLandmark.computing => -.70,
      CampusLandmark.avicenna => -.54,
      CampusLandmark.lectureHalls => -.44,
      CampusLandmark.sharifPlus => -1.02,
      CampusLandmark.mosque => -.43,
    };
    _block(canvas, -1.11, signTop, 1.11, signTop + .32, _blue);
    _drawLabel(canvas, _signs[building]!, Offset(-1.06, signTop));
  }

  void _physics(Canvas canvas) {
    _block(canvas, -1.58, -1.46, 1.58, -.12, _brick);
    _block(canvas, -1.65, -1.50, 1.65, -1.36, _cream);
    _windows(canvas, left: -1.4, top: -1.23, columns: 6, rows: 2);
    _block(canvas, -.91, -1.41, .91, -.20, _shadow);
    _block(canvas, -.78, -1.34, .78, -.30, _glass);
    for (final x in [-.52, -.26, 0.0, .26, .52]) {
      _block(canvas, x, -1.34, x + .025, -.30, _cream);
    }
    _shape(canvas, const [
      Offset(-1.02, -1.49),
      Offset(.59, -1.70),
      Offset(1.02, -1.44),
      Offset(-1.02, -1.35),
    ], _shadow);
    for (final x in [-.90, .82]) {
      _block(canvas, x, -.89, x + .08, -.22, _cream);
    }
  }

  void _computing(Canvas canvas) {
    _block(canvas, -1.53, -1.38, 1.48, -.10, const Color(0xFFCCA88C));
    _block(canvas, -.92, -2.04, .94, -.20, const Color(0xFFDFC6AA));
    for (var floor = 0; floor < 6; floor++) {
      final y = -1.91 + floor * .27;
      _block(canvas, -.78, y, .79, y + .16, _glass);
      _block(canvas, -.95, y + .16, .97, y + .22, _cream);
      for (final x in [-.44, 0.0, .44]) {
        _block(canvas, x, y, x + .04, y + .16, _shadow);
      }
    }
    _block(canvas, -1.53, -.44, -.97, -.14, _blue);
    canvas.drawOval(
      const Rect.fromLTRB(.93, -.28, 1.58, -.08),
      _paint..color = const Color(0xFF76BED0),
    );
  }

  void _avicenna(Canvas canvas) {
    _block(canvas, -1.71, -1.32, 1.56, -.10, _brick);
    _windows(canvas, left: -1.54, top: -1.19, columns: 7, rows: 3);
    for (final y in [-1.37, -.99, -.61]) {
      _block(canvas, -1.74, y, 1.59, y + .06, _cream);
    }
    _block(canvas, -.38, -2.81, .38, -.18, const Color(0xFFA9614B));
    for (final x in [-.28, .01, .22]) {
      _block(canvas, x, -2.72, x + .09, -1.07, const Color(0xFFDB9977));
    }
    for (final x in [-.4, -.1, .2]) {
      _block(canvas, x, -2.98, x + .18, -2.74, _brick);
    }
    const clock = Offset(0, -2.47);
    canvas.drawCircle(clock, .235, _paint..color = _shadow);
    canvas.drawCircle(clock, .189, _paint..color = _cream);
    _block(canvas, -.023, -2.60, .021, -2.45, _shadow);
    _block(canvas, -.023, -2.49, .106, -2.45, _shadow);
    _block(canvas, -.26, -.78, .26, -.22, _shadow);
  }

  void _lectureHalls(Canvas canvas) {
    // A stylized row of lecture rooms and covered entries.
    _block(canvas, -1.73, -.81, 1.73, -.08, const Color(0xFFBE8468));
    for (var bay = -1; bay <= 1; bay++) {
      final x = bay * 1.08;
      _shape(canvas, [
        Offset(x - .53, -.78),
        Offset(x - .34, -1.03),
        Offset(x + .39, -1.03),
        Offset(x + .55, -.78),
      ], _cream);
      _block(canvas, x - .38, -.72, x + .38, -.24, _shadow);
      _block(canvas, x - .32, -.66, x + .32, -.29, _glass);
      _block(canvas, x - .045, -.70, x + .045, -.25, _cream);
    }
    _block(canvas, -1.58, -.24, 1.58, -.12, _cream);
  }

  void _sharifPlus(Canvas canvas) {
    _block(canvas, -1.53, -1.06, 1.53, -.08, const Color(0xFFF0C58E));
    _block(canvas, -1.59, -1.11, 1.59, -.99, _shadow);
    _block(canvas, -1.34, -.72, 1.34, -.15, _glass);
    for (final x in [-1.12, -.46, .22, .89]) {
      _block(canvas, x, -.73, x + .08, -.10, _cream);
    }
    for (var stripe = 0; stripe < 10; stripe++) {
      final x = -1.48 + stripe * .296;
      _shape(canvas, [
        Offset(x, -.72),
        Offset(x + .296, -.72),
        Offset(x + .315, -.53),
        Offset(x + .019, -.53),
      ], stripe.isEven ? const Color(0xFFB66251) : _cream);
    }
    _block(canvas, -.58, -.33, .54, -.20, _brick);
  }

  void _mosque(Canvas canvas) {
    _block(canvas, -1.49, -1.02, 1.49, -.09, const Color(0xFFD5A675));
    _block(canvas, -.74, -1.22, .74, -.12, _brick);
    final dome = Path()
      ..moveTo(-.78, -1.16)
      ..cubicTo(-.88, -1.61, -.24, -1.58, 0, -2.04)
      ..cubicTo(.24, -1.58, .88, -1.61, .78, -1.16)
      ..close();
    canvas.drawPath(dome, _paint..color = const Color(0xFF31898D));
    canvas.save();
    canvas.clipPath(dome);
    for (final x in [-.54, -.32, 0.0, .32, .54]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, -2.04)
          ..quadraticBezierTo(x * 1.7, -1.54, x, -1.14),
        _paint
          ..color = const Color(0xFF65B5A7)
          ..strokeWidth = .032
          ..style = PaintingStyle.stroke,
      );
    }
    _paint.style = PaintingStyle.fill;
    canvas.restore();
    _block(canvas, -.77, -1.22, .77, -1.12, _cream);
    for (final x in [-1.22, 1.22]) {
      _block(canvas, x - .12, -1.89, x + .12, -.10, _cream);
      _block(canvas, x - .17, -1.90, x + .17, -1.79, _brick);
      _shape(canvas, [
        Offset(x - .15, -1.90),
        Offset(x, -2.14),
        Offset(x + .15, -1.90),
      ], _blue);
    }
    canvas.drawPath(
      Path()
        ..moveTo(-.40, -.10)
        ..lineTo(-.40, -.68)
        ..quadraticBezierTo(-.35, -.91, 0, -1.03)
        ..quadraticBezierTo(.35, -.91, .40, -.68)
        ..lineTo(.40, -.10)
        ..close(),
      _paint..color = _shadow,
    );
  }

  void _windows(
    Canvas canvas, {
    required double left,
    required double top,
    required int columns,
    required int rows,
  }) {
    for (var column = 0; column < columns; column++) {
      for (var row = 0; row < rows; row++) {
        final x = left + column * .44;
        final y = top + row * .34;
        _block(canvas, x, y, x + .29, y + .21, _shadow);
        _block(canvas, x + .036, y + .024, x + .26, y + .17, _glass);
      }
    }
  }

  void _block(
    Canvas canvas,
    double left,
    double top,
    double right,
    double bottom,
    Color color,
  ) {
    canvas.drawRect(
      Rect.fromLTRB(left, top, right, bottom),
      _paint..color = color,
    );
  }

  void _shape(Canvas canvas, List<Offset> corners, Color color) {
    canvas.drawPath(Path()..addPolygon(corners, true), _paint..color = color);
  }

  void _drawLabel(Canvas canvas, Paragraph paragraph, Offset position) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.scale(.01);
    canvas.drawParagraph(paragraph, Offset.zero);
    canvas.restore();
  }

  Paragraph _label(String text, double width, double size) =>
      (ParagraphBuilder(
              ParagraphStyle(
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                maxLines: 1,
              ),
            )
            ..pushStyle(
              TextStyle(color: _cream, fontFamily: 'Vazirmatn', fontSize: size),
            )
            ..addText(text))
          .build()
        ..layout(ParagraphConstraints(width: width));
}
