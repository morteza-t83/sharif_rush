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
  for (final side in [-1, 1]) {
    final swing = math.cos(stride) * side * effort;
    final shoulder = Offset(side * (profile ? .12 : .205), -.724);
    final elbow = shoulder + Offset(profile ? swing * -.14 : side * .094, .145);
    final hand =
        elbow + Offset(profile ? .12 : -side * .035, -.08 + swing * .086);
    limb(shoulder, elbow, .131, ink);
    limb(shoulder, elbow, .092, uniform);
    limb(elbow, hand, .074, uniform);
    canvas.drawCircle(hand, .045, paint..color = skin);
  }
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

  final head = Offset(profile ? .074 : 0, -.908 - .025 * effort);
  canvas.drawCircle(head, .195, paint..color = ink);
  canvas.drawCircle(head, .167, paint..color = skin);
  if (guard) {
    rounded(
      Rect.fromCenter(
        center: head.translate(.012, -.079),
        width: .431,
        height: .16,
      ),
      .058,
      ink,
    );
    rounded(
      Rect.fromCenter(
        center: head.translate(0, -.104),
        width: .324,
        height: .093,
      ),
      .035,
      uniform,
    );
    if (profile) {
      limb(head.translate(.066, -.05), head.translate(.235, -.048), .035, ink);
      canvas.drawCircle(head.translate(.113, -.017), .019, paint..color = ink);
    } else {
      rounded(
        Rect.fromCenter(
          center: head.translate(0, -.048),
          width: .145,
          height: .036,
        ),
        .017,
        gold,
      );
      rounded(
        Rect.fromCenter(
          center: head.translate(0, .051),
          width: .25,
          height: .125,
        ),
        .046,
        ink,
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
