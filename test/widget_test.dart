import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/app/app.dart';
import 'package:sharif_rush/app/bootstrap.dart';
import 'package:sharif_rush/app/persian_digits.dart';
import 'package:sharif_rush/game/components/obstacle.dart';
import 'package:sharif_rush/game/overlays/game_over_overlay.dart';
import 'package:sharif_rush/game/overlays/capture_animation.dart';
import 'package:sharif_rush/game/overlays/run_hud.dart';
import 'package:sharif_rush/game/sharif_rush_game.dart';
import 'package:sharif_rush/game/systems/difficulty_system.dart';
import 'package:sharif_rush/game/track/track_projection.dart';
import 'package:sharif_rush/game/track/track_section.dart';
import 'package:sharif_rush/models/game_configuration.dart';
import 'package:sharif_rush/models/run_state.dart';
import 'package:sharif_rush/services/configuration_loader.dart';
import 'package:sharif_rush/services/profile_store.dart';
import 'package:sharif_rush/state/profile_state.dart';

import 'support/changed_bundle.dart';
import 'support/recording_audio.dart';
import 'support/test_profile_store.dart';

void main() {
  testWidgets(
    'startup retries and asks before recovering an unreadable profile',
    (tester) async {
      final attempts = <bool>[];
      final audio = RecordingAudio();
      await tester.pumpWidget(
        SharifRushApp(
          createAudio: () => audio,
          loadData: ({bool recoverProfile = false}) async {
            attempts.add(recoverProfile);
            if (attempts.length == 1) throw StateError('Storage unavailable');
            throw const UnreadablePlayerProfile();
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('بارگذاری بازی انجام نشد.'), findsOneWidget);

      await tester.tap(find.text('تلاش دوباره'));
      await tester.pumpAndSettle();
      final recover = find.text('ساخت پروفایل تازه');
      expect(find.text('پروفایل ذخیره‌شده خوانده نشد.'), findsOneWidget);
      await tester.tap(recover);
      await tester.pumpAndSettle();
      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();
      expect(attempts, [false, false]);

      await tester.tap(recover);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'ساخت پروفایل تازه'),
        ),
      );
      await tester.pumpAndSettle();
      expect(attempts, [false, false, true]);
    },
  );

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
            initialLives: game.initialLives,
            onPause: game.pauseRun,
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

    final coins = item.definition!.coinValue;
    expect(find.text('سکه: ${persianDigits(coins)}'), findsOneWidget);
    expect(
      find.text('امتیاز: ${persianDigits(game.distance.floor() + 2 * coins)}'),
      findsOneWidget,
    );
  });

  testWidgets(
    'narrow RTL HUD shows hearts and leaves active power-ups to gameplay',
    (tester) async {
      tester.view.physicalSize = const Size(300, 560);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final config = (await tester.runAsync(
        () => loadConfiguration(rootBundle),
      ))!;
      final display = ValueNotifier<RunDisplay>((
        score: 12345678,
        remainingLives: 1,
        collectedCoins: 98765,
        shieldActive: true,
        magnetRemaining: 3.2,
        pickupFeedback: PickupFeedback.magnetActivated,
        missionProgress: [
          for (final mission in config.missions.take(3))
            (mission: mission, progress: mission.target - 1),
        ],
        missionRewardCoins: 0,
      ));
      addTearDown(display.dispose);
      var paused = false;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.45)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: RunHud(
                  display: display,
                  initialLives: 3,
                  onPause: () => paused = true,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      for (final label in ['امتیاز: ۱۲۳۴۵۶۷۸', 'سکه: ۹۸۷۶۵']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      expect(find.textContaining(' از '), findsNWidgets(3));
      expect(find.text('جان: ۱'), findsNothing);
      expect(find.text('سپر فعال'), findsNothing);
      expect(find.textContaining('آهنربا'), findsNothing);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsNWidgets(2));
      await tester.tap(find.byTooltip('توقف'));
      expect(paused, isTrue);
    },
  );

  testWidgets('distant preview rows keep the original logical spawn horizon', (
    tester,
  ) async {
    final config = (await tester.runAsync(
      () => loadConfiguration(rootBundle),
    ))!;
    final rendered = _seededGame(config);
    final headless = _seededGame(config);
    addTearDown(headless.onDispose);
    await tester.pumpWidget(GameWidget(game: rendered));
    await tester.pump();
    expect(rendered.previewObstacleRows, greaterThan(0));
    for (final totalTime in [3.0, 7.0, 12.0]) {
      rendered.update(totalTime - rendered.elapsedTime);
      headless.update(totalTime - headless.elapsedTime);
      expect(
        rendered.trackSections.map((row) => row.obstacles),
        equals(headless.trackSections.map((row) => row.obstacles)),
      );
      expect(rendered.collectibles, equals(headless.collectibles));
      expect(
        rendered.display.value.remainingLives,
        headless.display.value.remainingLives,
      );
      expect(rendered.elapsedTime, closeTo(headless.elapsedTime, 1e-8));
    }
  });

  testWidgets(
    'at the speed cap a visible obstacle can render beyond the opening horizon',
    (tester) async {
      final config = (await tester.runAsync(
        () => loadConfiguration(rootBundle),
      ))!;
      final game = _seededGame(config);
      final difficulty = DifficultySystem(config.gameplay);
      await tester.pumpWidget(GameWidget(game: game));
      await tester.pump();
      expect(game.obstacleFarDepth, TrackProjection.farDepth);
      expect(game.obstacleFullDepth, TrackProjection.fullOpacityDepth);
      while (game.elapsedTime < 122) {
        final row = game.trackSections.firstWhere(
          (row) => row.end + runnerHalfLength > game.distance + 1e-8,
        );
        _steerToLane(game, row.safeLane);
        final clear =
            difficulty.timeAtDistance(row.end + runnerHalfLength) + 1e-8;
        game.update(clear - game.elapsedTime);
      }
      expect(game.forwardSpeed, config.gameplay.maximumSpeed);
      expect(game.display.value.remainingLives, 3);
      final distant = game.descendants().whereType<Obstacle>().firstWhere((
        obstacle,
      ) {
        final depth = obstacle.placement.hitbox.center.dy - game.distance;
        return depth > TrackProjection.farDepth &&
            depth < game.obstacleFarDepth - 5;
      });
      expect(
        game.trackSections.expand((row) => row.obstacles),
        isNot(contains(distant.placement)),
      );
      final viewSize = tester.getSize(find.byType(GameWidget<SharifRushGame>));
      final recorder = ui.PictureRecorder();
      distant.render(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      final pixels = (await tester.runAsync(() async {
        final image = await picture.toImage(
          viewSize.width.ceil(),
          viewSize.height.ceil(),
        );
        try {
          return await _imagePixels(image);
        } finally {
          image.dispose();
          picture.dispose();
        }
      }))!;
      expect(pixels.any((channel) => channel != 0), isTrue);
    },
  );

  for (final speed in [8, 20]) {
    testWidgets(
      'pickups render in the distant fade at $speed m/s before activation',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const path = 'assets/config/gameplay.json';
        final (config, emptyView) = (await tester.runAsync(() async {
          final source = jsonDecode(
            await rootBundle.loadString(path),
          ) as Map<String, dynamic>;
          Future<GameConfiguration> load(double lead) => loadConfiguration(
            ChangedBundle(
              path,
              jsonEncode({
                ...source,
                'initialSpeed': speed,
                'maximumSpeed': speed,
                'collectibleMinInterval': 1.5,
                'collectibleMaxInterval': 1.5,
                'collectibleMinCount': 2,
                'collectibleMaxCount': 2,
                'collectibleLeadSeconds': lead,
                'obstacleMinExtraGapSeconds': 30,
                'obstacleMaxExtraGapSeconds': 30,
                'powerUpChance': 1,
                'powerUpCooldownSeconds': 1,
              }),
            ),
          );
          return (await load(2), await load(100));
        }))!;
        final visible = _seededGame(config);
        final baseline = _seededGame(emptyView);
        final headless = _seededGame(config);
        addTearDown(headless.onDispose);

        await tester.pumpWidget(
          GameWidget(key: ObjectKey(visible), game: visible),
        );
        await tester.pump();
        expect(visible.collectibles, isEmpty);
        final distant = visible.previewCollectibles.where(
          (item) =>
              item.hitbox.center.dy - visible.distance > 110 &&
              item.hitbox.center.dy - visible.distance < 145,
        );
        final regions = <Rect>[];
        for (final powerUp in [false, true]) {
          final placement = distant.firstWhere(
            (item) => (item.powerUp != null) == powerUp,
          );
          final center = placement.hitbox.center;
          final point = visible.projectTrackPoint(
            center.dx,
            center.dy - visible.distance,
          );
          regions.add(
            Rect.fromLTRB(
              point.position.dx - point.scale * .34,
              point.position.dy - point.scale * .65,
              point.position.dx + point.scale * .34,
              point.position.dy - point.scale * .12,
            ),
          );
        }
        final previews = [
          for (final bounds in regions)
            await _renderGamePixels(tester, visible, bounds: bounds),
        ];

        for (final elapsed in [1.49, 1.5, 3.0, 7.0]) {
          visible.update(elapsed - visible.elapsedTime);
          headless.update(elapsed - headless.elapsedTime);
          expect(visible.collectibles, equals(headless.collectibles));
          expect(
            visible.display.value.remainingLives,
            headless.display.value.remainingLives,
          );
          expect(
            visible.display.value.collectedCoins,
            headless.display.value.collectedCoins,
          );
        }

        await tester.pumpWidget(
          GameWidget(key: ObjectKey(baseline), game: baseline),
        );
        await tester.pump();
        expect(baseline.previewCollectibles, isEmpty);
        for (final (index, bounds) in regions.indexed) {
          expect(
            previews[index],
            isNot(
              orderedEquals(
                await _renderGamePixels(tester, baseline, bounds: bounds),
              ),
            ),
            reason: index == 0
                ? 'Distant collectible art'
                : 'Distant power-up art',
          );
        }
      },
    );
  }

  testWidgets('capture depicts every selectable runner and chaser pairing', (
    tester,
  ) async {
    final config = (await tester.runAsync(
      () => loadConfiguration(rootBundle),
    ))!;
    final images = <Uint8List>[];
    final boundaryKey = GlobalKey();
    final semantics = tester.ensureSemantics();
    try {
      final runners = config.characters.where(
        (item) => item.role == CharacterRole.runner,
      );
      final chasers = config.characters.where(
        (item) => item.role == CharacterRole.chaser,
      );
      for (final runner in runners) {
        for (final chaser in chasers) {
          await tester.pumpWidget(
            MaterialApp(
              home: Center(
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: CaptureAnimation(
                    key: ValueKey((runner.id, chaser.id)),
                    runner: runner,
                    chaser: chaser,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final capture = find.bySemanticsLabel('${chaser.name} دونده را گرفت');
          expect(capture, findsOneWidget);
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final pixels = (await tester.runAsync(() async {
            final image = await boundary.toImage();
            try {
              return await _imagePixels(image);
            } finally {
              image.dispose();
            }
          }))!;
          expect(pixels.any((channel) => channel != 0), isTrue);
          for (final earlier in images) {
            expect(pixels, isNot(orderedEquals(earlier)));
          }
          images.add(pixels);
        }
      }
      expect(images, hasLength(6));
    } finally {
      semantics.dispose();
    }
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
    final audio = RecordingAudio();
    await tester.pumpWidget(
      SharifRushApp(
        data: data,
        createGame: _seededGame,
        createAudio: () => audio,
      ),
    );
    await tester.pumpAndSettle();

    final title = find.text('فرار از شریف');
    expect(title, findsOneWidget);
    expect(audio.music, [true]);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
    expect(find.text('برای تغییر مسیر، به چپ یا راست بکشید.'), findsOneWidget);
    expect(find.text('بهترین امتیاز: ۱۲۰'), findsOneWidget);
    expect(find.text('موجودی سکه: ۷۵'), findsOneWidget);

    await tester.tap(find.text('جدول رکوردها'));
    await tester.pumpAndSettle();
    final entry = find.text('امتیاز: ۱۲۰');
    expect(entry, findsOneWidget);
    expect(Directionality.of(tester.element(entry)), TextDirection.rtl);
    expect(find.text('مسافت: ۱۰۰٫۵ متر'), findsOneWidget);
    expect(find.text('سکه: ۱۰'), findsOneWidget);
    expect(find.textContaining('تاریخ ثبت:'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('امتیاز: ۰'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNWidgets(3));
    expect(find.textContaining('۰ از '), findsNWidgets(3));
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

    tester.view.physicalSize = const Size(430, 900);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('توقف').hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.favorite).hitTestable(), findsNWidgets(3));
    expect(find.textContaining('۰ از '), findsWidgets);
    await tester.drag(gameView, const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.runnerLane, 0);
    await tester.drag(gameView, const Offset(120, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.runnerLane, 1);

    await tester.tap(find.byTooltip('توقف'));
    await tester.pump();
    final distance = game.distance;
    await tester.dragFrom(tester.getCenter(gameView), const Offset(-120, 0));
    await tester.pump(const Duration(seconds: 1));
    expect(game.distance, distance);
    expect(game.runnerLane, 1);

    await tester.tap(find.text('ادامه'));
    await tester.pump();
    await tester.drag(gameView, const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 250));
    expect(game.distance, greaterThan(distance));
    expect(game.runnerLane, 0);

    _collectFirstItem(game);
    final abandonedCoins =
        game.display.value.collectedCoins +
        game.display.value.missionRewardCoins;
    expect(abandonedCoins, greaterThan(0));
    Navigator.of(tester.element(gameView)).pop();
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(audio.transitions.last, 'reset');
    expect(audio.music, [true]);
    expect(data.profile.profile.leaderboard, hasLength(2));
    expect(data.profile.profile.coinBalance, 75 + abandonedCoins);

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final freshGame = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    expect(freshGame, isNot(same(game)));
    expect(freshGame.runnerLane, 0);
    expect(find.text('امتیاز: ۰'), findsOneWidget);

    await tester.pump();
    _collectFirstItem(freshGame);
    _runIntoObstacles(freshGame);
    await tester.pump();
    expect(find.text('پایان بازی'), findsOneWidget);
    expect(audio.transitions.last, 'finish');
    expect(audio.sounds.last, RunSound.damage);
    expect(audio.music, [true]);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    try {
      final capture = find.bySemanticsLabel('نگهبان دانشگاه دونده را گرفت');
      expect(capture, findsOneWidget);
      expect(freshGame.paused, isTrue);
      final frozenTime = freshGame.elapsedTime;
      final captureBounds = tester.getRect(capture);
      final firstPose = await _renderPixels(tester, captureBounds);
      final frozenTrack = await _renderGamePixels(tester, freshGame);
      expect(frozenTrack.any((channel) => channel != 0), isTrue);
      await tester.pump(const Duration(milliseconds: 330));
      expect(
        await _renderPixels(tester, captureBounds),
        isNot(orderedEquals(firstPose)),
      );
      expect(
        await _renderGamePixels(tester, freshGame),
        orderedEquals(frozenTrack),
      );
      expect(freshGame.elapsedTime, frozenTime);
    } finally {
      semantics.dispose();
    }
    final coins = freshGame.display.value.collectedCoins;
    expect(coins, greaterThan(0));
    expect(
      find.text('سکه‌های جمع‌آوری‌شده: ${persianDigits(coins)}'),
      findsOneWidget,
    );
    final reward = freshGame.display.value.missionRewardCoins;
    expect(
      find.text('پاداش مأموریت‌ها: ${persianDigits(reward)}'),
      findsOneWidget,
    );
    final score = freshGame.display.value.score;
    expect(find.text('امتیاز نهایی: ${persianDigits(score)}'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(GameOverOverlay),
        matching: find.text('بهترین امتیاز: ${persianDigits(max(120, score))}'),
      ),
      findsOneWidget,
    );
    expect(data.profile.profile.leaderboard, hasLength(3));
    expect(
      data.profile.profile.coinBalance,
      75 + abandonedCoins + coins + reward,
    );
    expect(find.byTooltip('توقف'), findsNothing);
    final finalDistance = freshGame.distance;
    await tester.pump(const Duration(seconds: 2));
    expect(freshGame.distance, finalDistance);

    await tester.tap(find.text('شروع دوباره'));
    await tester.pump();
    expect(data.profile.profile.leaderboard, hasLength(3));
    expect(
      data.profile.profile.coinBalance,
      75 + abandonedCoins + coins + reward,
    );
    expect(find.text('امتیاز: ۰'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNWidgets(3));
    expect(find.textContaining('۰ از '), findsNWidgets(3));
    expect(find.text('سکه: ۰'), findsOneWidget);

    Navigator.of(tester.element(gameView)).pop();
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(data.profile.profile.leaderboard, hasLength(3));
    expect(
      data.profile.profile.coinBalance,
      75 + abandonedCoins + coins + reward,
    );
  });

  testWidgets('background during loading still requires explicit resume', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final data = (await tester.runAsync(loadAppData))!;
    addTearDown(data.profile.dispose);
    final ready = Completer<void>();
    final game = _LoadingGame(data.configuration, ready.future);
    await tester.pumpWidget(
      SharifRushApp(
        data: data,
        createGame: (_) => game,
        createAudio: RecordingAudio.new,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('شروع'));
    await tester.pump();
    expect(game.isMounted, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    ready.complete();
    await tester.pumpAndSettle();

    expect(game.isMounted, isTrue);
    expect(game.elapsedTime, 0);
    expect(find.text('ادامه'), findsOneWidget);
    await tester.tap(find.text('ادامه'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.elapsedTime, greaterThan(0));
  });

  testWidgets('background and Back pause the run until the player acts', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final data = (await tester.runAsync(loadAppData))!;
    addTearDown(data.profile.dispose);
    final audio = RecordingAudio();
    await tester.pumpWidget(
      SharifRushApp(
        data: data,
        createGame: _seededGame,
        createAudio: () => audio,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('تنظیمات صدا'));
    await tester.pumpAndSettle();
    final music = find.widgetWithText(SwitchListTile, 'موسیقی');
    final effects = find.widgetWithText(SwitchListTile, 'جلوه‌های صوتی');
    expect(Directionality.of(tester.element(music)), TextDirection.rtl);
    await tester.tap(music);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(music).value, isFalse);
    expect(tester.widget<SwitchListTile>(effects).value, isTrue);
    expect(audio.music, [true, false]);
    await tester.tap(music);
    await tester.pumpAndSettle();
    expect(audio.music, [true, false, true]);
    await tester.tap(find.text('بستن'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final gameView = find.byType(GameWidget<SharifRushGame>);
    final game = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    await tester.pump();
    expect(audio.transitions, [true]);
    _collectFirstItem(game);
    expect(audio.sounds, contains(RunSound.collection));
    final elapsed = game.elapsedTime;
    final distance = game.distance;
    final lane = game.runnerLane;
    final run = game.display.value;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 2));
    final resume = find.text('ادامه');
    expect(resume, findsOneWidget);
    expect(audio.transitions, [true, 'pause']);
    expect(audio.music, [true, false, true, false, true]);
    expect(Directionality.of(tester.element(resume)), TextDirection.rtl);
    expect(game.elapsedTime, elapsed);
    expect(game.distance, distance);
    expect(game.runnerLane, lane);
    expect(game.display.value, run);

    await tester.tap(resume);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.elapsedTime, greaterThan(elapsed));
    expect(audio.transitions, [true, 'pause', true]);
    expect(
      tester.widget<GameWidget<SharifRushGame>>(gameView).game,
      same(game),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(resume, findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    final pausedTime = game.elapsedTime;

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('انصراف'));
    await tester.pumpAndSettle();
    expect(resume, findsOneWidget);
    expect(game.elapsedTime, pausedTime);
    expect(data.profile.profile.leaderboard, isEmpty);
    final abandoned = game.display.value;

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('خروج از بازی'));
    await tester.pumpAndSettle();
    expect(find.text('فرار از شریف'), findsOneWidget);
    expect(data.profile.profile.leaderboard.single.score, abandoned.score);
    expect(
      data.profile.profile.coinBalance,
      run.collectedCoins + run.missionRewardCoins,
    );
  });

  testWidgets('pause restart settles the old run and resets a damaged runner', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final data = (await tester.runAsync(loadAppData))!;
    addTearDown(data.profile.dispose);
    await tester.pumpWidget(
      SharifRushApp(
        data: data,
        createGame: _seededGame,
        createAudio: RecordingAudio.new,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final gameView = find.byType(GameWidget<SharifRushGame>);
    final game = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    await tester.pump();
    _collectFirstItem(game);
    _hitNextObstacle(game);
    expect(game.display.value.remainingLives, inInclusiveRange(1, 2));
    _steerToLane(game, 1);
    game.update(.4);
    expect(game.invulnerabilityRemaining, greaterThan(0));
    expect(game.runnerLane, 1);
    final abandoned = game.display.value;
    expect(abandoned.collectedCoins, greaterThan(0));

    await tester.tap(find.byTooltip('توقف'));
    await tester.pump();
    await tester.tap(find.text('شروع دوباره'));
    await tester.pump();
    final freshGame = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    expect(freshGame, isNot(same(game)));
    expect(freshGame.phase.value, RunPhase.playing);
    expect(freshGame.runnerLane, 0);
    expect(freshGame.elapsedTime, 0);
    expect(freshGame.distance, 0);
    expect(freshGame.invulnerabilityRemaining, 0);
    final reset = freshGame.display.value;
    expect(reset.score, 0);
    expect(reset.remainingLives, 3);
    expect(reset.collectedCoins, 0);
    expect(reset.shieldActive, isFalse);
    expect(reset.magnetRemaining, 0);
    expect(reset.pickupFeedback, isNull);
    expect(reset.missionRewardCoins, 0);
    expect(reset.missionProgress, hasLength(3));
    expect(
      reset.missionProgress.map((entry) => entry.progress),
      everyElement(0),
    );
    expect(data.profile.profile.leaderboard.single.score, abandoned.score);
    expect(
      data.profile.profile.coinBalance,
      abandoned.collectedCoins + abandoned.missionRewardCoins,
    );

    await tester.pump();
    await tester.tap(find.byTooltip('توقف'));
    await tester.pump();
    await tester.tap(find.text('بازگشت به منوی اصلی'));
    await tester.pumpAndSettle();
    expect(find.text('فرار از شریف'), findsOneWidget);
    expect(data.profile.profile.leaderboard.single.score, abandoned.score);
    expect(
      data.profile.profile.coinBalance,
      abandoned.collectedCoins + abandoned.missionRewardCoins,
    );
  });

  testWidgets('a failed settlement remains retryable from the main menu', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final (data, store) = (await tester.runAsync(() async {
      final configuration = await loadConfiguration(rootBundle);
      final store = TestProfileStore(await SharedPreferences.getInstance());
      final profile = await ProfileState.open(store, configuration);
      return ((configuration: configuration, profile: profile), store);
    }))!;
    addTearDown(data.profile.dispose);
    await tester.pumpWidget(
      SharifRushApp(
        data: data,
        createGame: _seededGame,
        createAudio: RecordingAudio.new,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('شروع'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final gameView = find.byType(GameWidget<SharifRushGame>);
    final game = tester.widget<GameWidget<SharifRushGame>>(gameView).game!;
    await tester.pump();
    var saveAttempts = 0;
    store.beforeSave = () async {
      saveAttempts++;
      throw StateError('Save failed');
    };
    _collectFirstItem(game);
    _runIntoObstacles(game);
    final score = game.display.value.score;
    final coins = game.display.value.collectedCoins;
    expect(coins, greaterThan(0));
    await tester.pump();
    expect(find.text('ذخیرهٔ نتیجه انجام نشد.').hitTestable(), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('بهترین امتیاز: ۰'), findsOneWidget);
    expect(find.text('موجودی سکه: ۰'), findsOneWidget);
    expect(find.text('ذخیرهٔ نتیجه انجام نشد.'), findsOneWidget);
    expect(saveAttempts, 1);

    store.beforeSave = null;
    await tester.tap(find.text('تلاش دوباره برای ذخیره'));
    await tester.pumpAndSettle();
    expect(find.text('ذخیرهٔ نتیجه انجام نشد.'), findsNothing);
    expect(find.text('بهترین امتیاز: ${persianDigits(score)}'), findsOneWidget);
    final balance = coins + game.display.value.missionRewardCoins;
    expect(find.text('موجودی سکه: ${persianDigits(balance)}'), findsOneWidget);
    expect(store.load()!.leaderboard.single.score, score);

    final platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    expect(await tester.binding.handlePopRoute(), isFalse);
    expect(platformCalls, contains('SystemNavigator.pop'));
  });
}

SharifRushGame _seededGame(GameConfiguration configuration) => SharifRushGame(
  configuration,
  random: Random(3),
  collectibleRandom: Random(7),
  missionRandom: Random(11),
);

class _LoadingGame extends SharifRushGame {
  _LoadingGame(super.configuration, this.loadGate)
    : super(random: Random(3), collectibleRandom: Random(7));

  final Future<void> loadGate;

  @override
  Future<void> onLoad() async {
    await loadGate;
    await super.onLoad();
  }
}

void _collectFirstItem(SharifRushGame game) {
  game.update(3 - game.elapsedTime);
  final item = game.collectibles.first;
  _steerToLane(game, item.hitbox.center.dx.round());
  game.update((item.hitbox.top - game.distance) / game.forwardSpeed);
}

void _runIntoObstacles(SharifRushGame game) {
  for (var attempt = 0; attempt < 12 && !game.isGameOver; attempt++) {
    _hitNextObstacle(game);
  }
  expect(game.isGameOver, isTrue);
}

void _hitNextObstacle(SharifRushGame game) {
  final minimumDepth = game.forwardSpeed * (game.invulnerabilityRemaining + .5);
  final obstacle = game.trackSections
      .expand((section) => section.obstacles)
      .firstWhere((item) => item.hitbox.top > game.distance + minimumDepth);
  _steerToLane(game, obstacle.hitbox.center.dx.round());
  game.update((obstacle.hitbox.top - game.distance) / game.forwardSpeed);
}

void _steerToLane(SharifRushGame game, int lane) {
  final delta = lane - game.runnerLane.round();
  for (var step = 0; step < delta.abs(); step++) {
    if (delta < 0) {
      game.swipeLeft();
    } else {
      game.swipeRight();
    }
  }
}

Future<Uint8List> _renderPixels(WidgetTester tester, Rect bounds) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(bounds);
    try {
      return await _imagePixels(image);
    } finally {
      image.dispose();
    }
  }))!;
}

Future<Uint8List> _renderGamePixels(
  WidgetTester tester,
  SharifRushGame game, {
  Rect? bounds,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (bounds != null) canvas.translate(-bounds.left, -bounds.top);
  game.render(canvas);
  final picture = recorder.endRecording();
  try {
    return (await tester.runAsync(() async {
      final image = await picture.toImage(
        bounds?.width.ceil() ?? 430,
        bounds?.height.ceil() ?? 900,
      );
      try {
        return await _imagePixels(image);
      } finally {
        image.dispose();
      }
    }))!;
  } finally {
    picture.dispose();
  }
}

Future<Uint8List> _imagePixels(ui.Image image) async {
  final bytes = (await image.toByteData())!;
  return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
}
