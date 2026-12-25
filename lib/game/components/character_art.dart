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
}) {
  const ink = Color(0xFF203141);
  const skin = Color(0xFFE7AE80);
  const gold = Color(0xFFFFCB73);
  final uniform = Color(character.shirtColor);
  final guard = character.role == CharacterRole.chaser;
  final campus = switch (character.id) {
    'runner-campus' || 'chaser-campus' => true,
    _ => false,
  };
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
      .045,
      campus ? gold : const Color(0xFFE9F4EF),
    );
  }

  canvas.save();
  canvas.translate(profile ? .048 : 0, -bob - .019 * effort);
  void arm(int side) {
    final swing = math.cos(stride) * side * effort;
    final shoulder = Offset(side * (profile ? .12 : .205), -.724);
    final elbow =
        shoulder +
        Offset(
          profile ? -.13 + swing * -.14 : side * (.087 + swing * .035),
          .145 + swing * .041,
        );
    final angle = profile
        ? -.87 - swing * .29
        : -math.pi / 2 - side * (.28 + swing * .20);
    final direction = Offset(math.cos(angle), math.sin(angle));
    final wrist = elbow + direction * .111;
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
      paint..color = skin,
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

  if (guard) {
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
      campus ? gold : const Color(0xFF97DBC4),
    );
    limb(Offset(back - .052, -.573), Offset(back + .052, -.573), .025, ink);
  }

  arm(nearArm);

  final head = Offset(profile ? .074 : 0, -.908 - .025 * effort);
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
    rounded(
      Rect.fromCenter(
        center: head.translate(profile ? -.045 : 0, -.026),
        width: profile ? .252 : .354,
        height: .268,
      ),
      .081,
      ink,
    );
    if (profile) {
      canvas.drawCircle(head.translate(.112, -.012), .019, paint..color = ink);
    }
    if (campus) {
      rounded(
        Rect.fromCenter(
          center: head.translate(0, -.063),
          width: .34,
          height: .040,
        ),
        .018,
        gold,
      );
    }
  }
  canvas.restore();
}
