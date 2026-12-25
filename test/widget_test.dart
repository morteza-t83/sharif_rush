import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/app/app.dart';
import 'package:sharif_rush/app/bootstrap.dart';
import 'package:sharif_rush/app/persian_digits.dart';
import 'package:sharif_rush/game/overlays/run_hud.dart';
import 'package:sharif_rush/game/sharif_rush_game.dart';
import 'package:sharif_rush/services/configuration_loader.dart';

void main() {
  testWidgets('the HUD shows run coins and score after a pickup', (
    tester,
  ) async {
    final config = (await tester.runAsync(
      () => loadConfiguration(rootBundle),
    ))!;
    final game = SharifRushGame(
      config,
      random: Random(3),
      collectibleRandom: Random(7),
    );
    addTearDown(game.onDispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RunHud(
            display: game.display,
            isPaused: false,
            onTogglePause: game.togglePause,
          ),
        ),
      ),
    );
    expect(find.text('سکه: ۰'), findsOneWidget);

    game.update(3);
    final item = game.collectibles.first;
    final lane = item.hitbox.center.dx.round();
    if (lane < 0) game.swipeLeft();
    if (lane > 0) game.swipeRight();
    game.update((item.hitbox.top - game.distance) / game.forwardSpeed);
    await tester.pump();

    final coins = item.definition.coinValue;
    expect(find.text('سکه: ${persianDigits(coins)}'), findsOneWidget);
    expect(
      find.text('امتیاز: ${persianDigits(game.distance.floor() + 2 * coins)}'),
      findsOneWidget,
    );
  });

  testWidgets('starts and steers a fresh run from the Persian RTL menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'playerProfile': '''
        {"coinBalance": 75, "unlockedCharacterIds": ["runner-student", "chaser-guard"],
         "selectedRunnerId": "runner-student", "selectedChaserId": "chaser-guard",
         "leaderboard": [{"score": 120, "distance": 100.5, "collectedCoins": 10,
                          "recordedAt": "2026-01-01T00:00:00Z"}],
         "musicEnabled": true, "soundEffectsEnabled": true}
      ''',
    });
    final data = (await tester.runAsync(loadAppData))!;
    addTearDown(data.profile.dispose);
    await tester.pumpWidget(SharifRushApp(data: data));
    await tester.pumpAndSettle();

    final title = find.text('دوندگی شریف');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
    expect(find.text('برای تغییر مسیر، به چپ یا راست بکشید.'), findsOneWidget);
    expect(find.text('بهترین امتیاز: ۱۲۰'), findsOneWidget);
    expect(find.text('موجودی سکه: ۷۵'), findsOneWidget);

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('امتیاز: ۰'), findsOneWidget);
    expect(find.text('جان: ۳'), findsOneWidget);
    expect(find.text('سکه: ۰'), findsOneWidget);
    expect(find.byTooltip('توقف'), findsOneWidget);

    final gameView = find.byType(GameWidget<SharifRushGame>);
    final game = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    await tester.pump();
    expect(game.isMounted, isTrue);
    await tester.drag(gameView, const Offset(120, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.runnerLane, 1);
    expect(find.text('امتیاز: ۲'), findsOneWidget);

    await tester.tap(find.byTooltip('توقف'));
    await tester.pump();
    final distance = game.distance;
    await tester.drag(gameView, const Offset(-120, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(game.distance, distance);
    expect(game.runnerLane, 1);

    await tester.tap(find.byTooltip('ادامه'));
    await tester.pump();
    await tester.drag(gameView, const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.distance, greaterThan(distance));
    expect(game.runnerLane, 0);

    Navigator.of(tester.element(gameView)).pop();
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final freshGame = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    expect(freshGame, isNot(same(game)));
    expect(freshGame.runnerLane, 0);
    expect(find.text('امتیاز: ۰'), findsOneWidget);

    await tester.pump();
    // Steer into a visible obstacle after each invulnerability window.
    for (var hit = 0; hit < 3 && !freshGame.isGameOver; hit++) {
      final minimumDepth =
          freshGame.forwardSpeed * (freshGame.invulnerabilityRemaining + .5);
      final obstacle = freshGame.trackSections
          .expand((s) => s.obstacles)
          .firstWhere((o) => o.hitbox.top > freshGame.distance + minimumDepth);
      final delta =
          obstacle.hitbox.center.dx.round() - freshGame.runnerLane.round();
      for (var step = 0; step < delta.abs(); step++) {
        if (delta < 0) {
          freshGame.swipeLeft();
        } else {
          freshGame.swipeRight();
        }
      }
      freshGame.update(
        (obstacle.hitbox.top - freshGame.distance) / freshGame.forwardSpeed,
      );
    }
    await tester.pump();
    expect(find.text('پایان بازی'), findsOneWidget);
    final coins = persianDigits(freshGame.display.value.collectedCoins);
    expect(find.text('سکه‌های جمع‌آوری‌شده: $coins'), findsOneWidget);
    expect(find.byTooltip('توقف'), findsNothing);
    final finalDistance = freshGame.distance;
    await tester.pump(const Duration(seconds: 2));
    expect(freshGame.distance, finalDistance);

    await tester.tap(find.text('بازگشت به منوی اصلی'));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
  });
}
