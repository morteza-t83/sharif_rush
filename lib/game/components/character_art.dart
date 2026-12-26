import 'dart:math' as math;
import 'dart:ui';

import '../../models/game_configuration.dart';

enum CharacterView { rear, profile }

/// Draws the same fictional character from the chase camera or in profile.
void drawCharacter(
  Canvas canvas,
  CharacterDefinition character, {
  CharacterView view = CharacterView.rear,
  double stride = 0,
  double effort = 1,
  double reachForward = 0,
  double startle = 0,
}) {
  const ink = Color(0xFF203141);
  const skin = Color(0xFFE7AE80);
  const gold = Color(0xFFFFCB73);
  final uniform = Color(character.shirtColor);
  // The replacement outfits keep the original shop IDs for saved profiles.
  final graduate = character.id == 'runner-campus';
  final professor = character.id == 'chaser-campus';
  final robot = character.id == 'runner-robot';
  final guard = character.role == CharacterRole.chaser && !professor;
  final hands = robot ? const Color(0xFFBFE4E4) : skin;
  final profile = view == CharacterView.profile;
  final paint = Paint();

  void rounded(Rect rect, double radius, Color color) => canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    paint..color = color,
  );

  void limb(Offset start, Offset end, double width, Color color) {
    canvas.drawLine(
      start,
      end,
      paint
        ..color = color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width,
    );
  }

  canvas.drawOval(
    const Rect.fromLTRB(-.36, -.08, .36, .08),
    paint..color = const Color(0x59203141),
  );

  final bob = math.sin(stride).abs() * .047 * effort;
  for (final side in [-1, 1]) {
    final phase = stride + (side == -1 ? math.pi : 0);
    // The stance foot travels toward the camera. The other foot lifts and
    // returns toward the horizon before the weight shifts again.
    final reach = math.cos(phase) * effort;
    final lift = math.max(0, math.sin(phase)) * effort;
    final hip = Offset(profile ? side * .058 : side * .123, -.45 - bob);
    final knee =
        hip + Offset(profile ? reach * .14 : side * .042, .18 - lift * .07);
    final ankle = Offset(
      profile ? reach * .30 + side * .065 : side * (.14 + lift * .022),
      -.075 - (profile ? 0 : reach * .064) - lift * .19,
    );
    limb(hip, knee, .145, ink);
    limb(knee, ankle, .11, ink);
    rounded(
      Rect.fromCenter(
        center: ankle.translate(profile ? .048 : 0, 0),
        width: profile ? .24 : .185,
        height: .096,
      ),
      robot ? .018 : .045,
      graduate || robot ? gold : const Color(0xFFE9F4EF),
    );
  }

  canvas.save();
  canvas.translate(profile ? .048 : 0, -bob - .019 * effort);
  void arm(int side) {
    final swing = math.cos(stride) * side * effort;
    final shoulder = Offset(side * (profile ? .12 : .205), -.724);
    final gesture = profile && side == 1 ? reachForward + startle * .6 : 0.0;
    final elbow =
        shoulder +
        Offset(
          profile
              ? -.13 + swing * -.14 + gesture * .33
              : side * (.087 + swing * .035),
          .145 + swing * .041 - gesture * .09,
        );
    final angle = profile
        ? -.87 - swing * .29 + gesture * .63
        : -math.pi / 2 - side * (.28 + swing * .20);
    final direction = Offset(math.cos(angle), math.sin(angle));
    final wrist = elbow + direction * (.111 + gesture * .093);
    limb(shoulder, elbow, .135, ink);
    limb(elbow, wrist, .105, ink);
    limb(shoulder, elbow, .093, uniform);
    limb(elbow, wrist, .069, uniform);
    canvas.save();
    canvas.translate(wrist.dx, wrist.dy);
    canvas.rotate(angle);
    // The cuff overlaps the hand's outline and keeps the silhouette connected.
    rounded(const Rect.fromLTRB(-.033, -.048, .088, .048), .034, ink);
    canvas.drawOval(
      const Rect.fromLTRB(.006, -.035, .077, .035),
      paint..color = hands,
    );
    canvas.restore();
  }

  final nearArm = profile ? 1 : (math.cos(stride) >= 0 ? 1 : -1);
  arm(-nearArm);
  final halfTorso = profile ? .17 : .25;
  rounded(Rect.fromLTRB(-halfTorso, -.79, halfTorso, -.39), .11, ink);
  rounded(
    Rect.fromLTRB(-halfTorso + .027, -.766, halfTorso - .027, -.425),
    .08,
    uniform,
  );

  if (graduate) {
    final hem = Path()
      ..moveTo(-halfTorso + .054, -.738)
      ..lineTo(halfTorso - .055, -.738)
      ..quadraticBezierTo(halfTorso + .06, -.46, halfTorso + .07, -.26)
      ..quadraticBezierTo(
        0,
        -.177 + math.cos(stride) * effort * .037,
        -halfTorso - .07,
        -.26,
      )
      ..quadraticBezierTo(-halfTorso - .044, -.46, -halfTorso + .054, -.738)
      ..close();
    canvas.drawPath(hem, paint..color = uniform);
    canvas.drawPath(
      hem,
      paint
        ..color = ink
        ..strokeWidth = .032
        ..style = PaintingStyle.stroke,
    );
    paint.style = PaintingStyle.fill;
    limb(const Offset(-.105, -.73), const Offset(0, -.544), .068, gold);
    limb(const Offset(.105, -.73), const Offset(0, -.544), .068, gold);
  } else if (robot) {
    rounded(Rect.fromLTRB(-halfTorso, -.769, halfTorso, -.40), .053, ink);
    rounded(
      Rect.fromLTRB(-halfTorso + .032, -.736, halfTorso - .032, -.432),
      .043,
      uniform,
    );
    rounded(
      const Rect.fromLTRB(-.105, -.685, .105, -.489),
      .04,
      const Color(0xFFBFE4E4),
    );
    for (final y in [-.637, -.579, -.521]) {
      limb(Offset(-.057, y), Offset(.058, y), .018, ink);
    }
  } else if (professor) {
    // Tweed jacket, shoulder strap and leather book satchel.
    limb(
      Offset(-halfTorso + .05, -.74),
      Offset(halfTorso - .034, -.466),
      .049,
      gold,
    );
    rounded(
      Rect.fromCenter(
        center: Offset(profile ? -.085 : .15, -.47),
        width: .22,
        height: .17,
      ),
      .029,
      ink,
    );
    rounded(
      Rect.fromCenter(
        center: Offset(profile ? -.085 : .15, -.47),
        width: .176,
        height: .099,
      ),
      .017,
      const Color(0xFFC99758),
    );
  } else if (guard) {
    rounded(
      Rect.fromLTRB(-halfTorso + .02, -.51, halfTorso - .02, -.45),
      .018,
      ink,
    );
    rounded(
      Rect.fromCenter(
        center: Offset(profile ? .043 : 0, -.677),
        width: profile ? .14 : .235,
        height: .074,
      ),
      .025,
      gold,
    );
  } else {
    final back = profile ? -.133 : 0.0;
    rounded(
      Rect.fromCenter(
        center: Offset(back, -.59),
        width: profile ? .21 : .38,
        height: .30,
      ),
      .088,
      ink,
    );
    rounded(
      Rect.fromCenter(
        center: Offset(back, -.59),
        width: profile ? .15 : .30,
        height: .235,
      ),
      .06,
      const Color(0xFF97DBC4),
    );
    limb(Offset(back - .052, -.573), Offset(back + .052, -.573), .025, ink);
  }

  arm(nearArm);

  final head = Offset(profile ? .074 : 0, -.908 - .025 * effort);
  if (robot) {
    rounded(
      Rect.fromCenter(center: head, width: .455, height: .347),
      .060,
      ink,
    );
    rounded(
      Rect.fromCenter(center: head, width: .388, height: .285),
      .045,
      const Color(0xFFBFE4E4),
    );
    rounded(
      Rect.fromCenter(
        center: head.translate(profile ? .054 : 0, -.015),
        width: .294,
        height: .133,
      ),
      .034,
      ink,
    );
    if (profile) {
      canvas.drawCircle(head.translate(.106, -.015), .031, paint..color = gold);
    } else {
      for (final x in [-.071, 0.0, .071]) {
        limb(
          head.translate(x, -.047),
          head.translate(x, .017),
          .025,
          const Color(0xFF79BDD1),
        );
      }
    }
    limb(head.translate(-.066, -.155), head.translate(-.098, -.27), .041, ink);
    canvas.drawCircle(head.translate(-.098, -.27), .036, paint..color = gold);
    canvas.restore();
    return;
  }
  canvas.drawCircle(head, .195, paint..color = ink);
  if (guard && !profile) {
    // At the rear only the ears and the nape show beneath the cap.
    for (final side in [-1, 1]) {
      rounded(
        Rect.fromCenter(
          center: head.translate(side * .173, .034),
          width: .067,
          height: .097,
        ),
        .028,
        skin,
      );
    }
    rounded(
      Rect.fromCenter(
        center: head.translate(0, .159),
        width: .137,
        height: .074,
      ),
      .026,
      skin,
    );
  } else {
    canvas.drawCircle(head, .167, paint..color = skin);
  }
  if (guard) {
    if (profile) {
      final brim = Path()
        ..moveTo(head.dx - .12, head.dy - .066)
        ..lineTo(head.dx + .24, head.dy - .068)
        ..quadraticBezierTo(
          head.dx + .25,
          head.dy - .034,
          head.dx + .19,
          head.dy - .021,
        )
        ..lineTo(head.dx - .105, head.dy - .018)
        ..close();
      canvas.drawPath(brim, paint..color = ink);
      canvas.drawCircle(head.translate(.111, .003), .019, paint..color = ink);
    }
    final crown = Path()
      ..moveTo(head.dx - .211, head.dy - .051)
      ..quadraticBezierTo(
        head.dx - .218,
        head.dy - .225,
        head.dx,
        head.dy - .224,
      )
      ..quadraticBezierTo(
        head.dx + .218,
        head.dy - .225,
        head.dx + .211,
        head.dy - .051,
      )
      ..quadraticBezierTo(
        head.dx,
        head.dy + .019,
        head.dx - .211,
        head.dy - .051,
      )
      ..close();
    canvas.drawPath(crown, paint..color = ink);
    final panel = Path()
      ..moveTo(head.dx - .172, head.dy - .068)
      ..quadraticBezierTo(
        head.dx - .17,
        head.dy - .194,
        head.dx,
        head.dy - .190,
      )
      ..quadraticBezierTo(
        head.dx + .17,
        head.dy - .194,
        head.dx + .172,
        head.dy - .068,
      )
      ..quadraticBezierTo(
        head.dx,
        head.dy - .017,
        head.dx - .172,
        head.dy - .068,
      )
      ..close();
    canvas.drawPath(panel, paint..color = uniform);
    if (!profile) {
      rounded(
        Rect.fromCenter(
          center: head.translate(0, -.037),
          width: .097,
          height: .032,
        ),
        .011,
        gold,
      );
    }
  } else {
    final hair = professor ? const Color(0xFFE7E0CE) : ink;
    rounded(
      Rect.fromCenter(
        center: head.translate(profile ? -.045 : 0, -.026),
        width: profile ? .252 : .354,
        height: .268,
      ),
      .081,
      hair,
    );
    if (profile) {
      final eye = head.translate(.112, -.012 - startle * .009);
      canvas.drawCircle(eye, .019 + startle * .012, paint..color = ink);
      if (professor) {
        final glasses = Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = .021;
        canvas.drawCircle(eye, .048, glasses);
      }
      if (startle > 0) {
        canvas.drawOval(
          Rect.fromCenter(
            center: head.translate(.126, .079),
            width: .041,
            height: .019 + startle * .043,
          ),
          paint..color = ink,
        );
      }
    }
    if (graduate) {
      rounded(
        Rect.fromCenter(
          center: head.translate(0, -.102),
          width: .337,
          height: .157,
        ),
        .031,
        ink,
      );
      canvas.drawPath(
        Path()..addPolygon([
          head.translate(-.268, -.184),
          head.translate(0, -.264),
          head.translate(.268, -.184),
          head.translate(0, -.105),
        ], true),
        paint..color = const Color(0xFF332B49),
      );
      final tassel = head.translate(
        .204 + math.sin(stride) * effort * .026,
        -.056,
      );
      limb(head.translate(.147, -.168), tassel, .018, gold);
      limb(tassel, tassel.translate(.007, .05), .036, gold);
    }
  }
  canvas.restore();
}
