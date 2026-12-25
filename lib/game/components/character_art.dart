import 'dart:ui';

import '../../models/game_configuration.dart';

/// Original fictional campus characters, in track-scale coordinates.
void drawCharacter(
  Canvas canvas,
  CharacterDefinition character, {
  double step = 0,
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
  for (final side in [-1, 1]) {
    final lift = side * step;
    final shoe = Offset(side * .15, -.10 + lift);
    limb(Offset(side * .12, -.46), shoe, .145, ink);
    rounded(
      Rect.fromCenter(center: shoe, width: .22, height: .11),
      .06,
      campus ? gold : const Color(0xFFE9F4EF),
    );
  }

  canvas.save();
  canvas.translate(0, -step.abs() * .24);
  for (final side in [-1, 1]) {
    final shoulder = Offset(side * .21, -.72);
    final hand = Offset(side * (.30 - side * step * .42), -.49 - side * step);
    limb(shoulder, hand, .13, ink);
    limb(shoulder, Offset.lerp(shoulder, hand, .72)!, .09, uniform);
    canvas.drawCircle(hand, .057, paint..color = skin);
  }
  rounded(const Rect.fromLTRB(-.25, -.79, .25, -.39), .12, ink);
  rounded(const Rect.fromLTRB(-.22, -.77, .22, -.42), .10, uniform);

  if (guard) {
    rounded(const Rect.fromLTRB(-.22, -.51, .22, -.46), .018, ink);
    rounded(const Rect.fromLTRB(.063, -.72, .15, -.63), .022, gold);
  } else {
    rounded(const Rect.fromLTRB(-.19, -.74, .19, -.45), .09, ink);
    rounded(
      const Rect.fromLTRB(-.15, -.71, .15, -.48),
      .06,
      campus ? gold : const Color(0xFF97DBC4),
    );
    limb(const Offset(-.10, -.58), const Offset(.10, -.58), .025, ink);
  }

  canvas.drawCircle(const Offset(0, -.91), .203, paint..color = ink);
  canvas.drawCircle(const Offset(0, -.90), .174, paint..color = skin);
  if (guard) {
    rounded(const Rect.fromLTRB(-.23, -1.12, .23, -.96), .06, ink);
    rounded(const Rect.fromLTRB(-.17, -1.10, .17, -1.01), .036, uniform);
    canvas.drawCircle(const Offset(0, -1.055), .028, paint..color = gold);
    for (final x in [-.068, .068]) {
      canvas.drawCircle(Offset(x, -.908), .022, paint..color = ink);
    }
    limb(const Offset(-.043, -.837), const Offset(.043, -.837), .022, ink);
  } else {
    rounded(const Rect.fromLTRB(-.18, -1.10, .18, -.82), .085, ink);
    if (campus) {
      rounded(const Rect.fromLTRB(-.19, -.98, .19, -.93), .022, gold);
    } else {
      rounded(
        const Rect.fromLTRB(-.09, -1.052, .08, -1.01),
        .02,
        const Color(0xFF6D4A3B),
      );
    }
  }
  canvas.restore();
}
