import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/leaderboard/leaderboard_screen.dart';
import '../features/menu/main_menu.dart';
import '../features/shop/shop_screen.dart';
import '../game/sharif_rush_game.dart';
import '../models/game_configuration.dart';
import '../services/run_audio.dart';
import 'bootstrap.dart';
import 'run_screen.dart';

class SharifRushApp extends StatefulWidget {
  const SharifRushApp({
    super.key,
    this.data,
    this.createGame = SharifRushGame.new,
    this.createAudio = FlameRunAudio.new,
  });

  final AppData? data;
  final RunAudio Function() createAudio;
  final SharifRushGame Function(GameConfiguration) createGame;

  @override
  State<SharifRushApp> createState() => _SharifRushAppState();
}

class _SharifRushAppState extends State<SharifRushApp>
    with WidgetsBindingObserver {
  static const _shopRoute = '/shop';
  static const _playRoute = '/play';
  static const _leaderboardRoute = '/leaderboard';

  late final RunAudio _audio;
  bool _musicPlaying = false;

  @override
  void initState() {
    super.initState();
    _audio = widget.createAudio();
    WidgetsBinding.instance.addObserver(this);
    widget.data?.profile.addListener(_syncAudio);
    _syncAudio();
  }

  @override
  void didUpdateWidget(SharifRushApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data?.profile == widget.data?.profile) return;
    oldWidget.data?.profile.removeListener(_syncAudio);
    widget.data?.profile.addListener(_syncAudio);
    _syncAudio();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncAudio();

  void _syncAudio() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final foreground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    final profile = widget.data?.profile.profile;
    final playing = foreground && (profile?.musicEnabled ?? false);
    if (foreground && (profile?.soundEffectsEnabled ?? false)) {
      _audio.prepareEffects();
    }
    if (playing == _musicPlaying) return;
    _musicPlaying = playing;
    _audio.setMusicEnabled(playing);
  }

  @override
  void dispose() {
    widget.data?.profile.removeListener(_syncAudio);
    WidgetsBinding.instance.removeObserver(this);
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appData = widget.data;
    return MaterialApp(
      title: 'دوندگی شریف',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        fontFamily: 'Vazirmatn',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B58)),
      ),
      home: appData == null
          ? const Scaffold(
              body: SafeArea(
                child: Center(child: Text('بارگذاری بازی انجام نشد.')),
              ),
            )
          : MainMenu(
              profile: appData.profile,
              onShop: (context) => Navigator.pushNamed(context, _shopRoute),
              onStart: (context) => Navigator.pushNamed(context, _playRoute),
              onLeaderboard: (context) =>
                  Navigator.pushNamed(context, _leaderboardRoute),
            ),
      routes: {
        if (appData != null)
          _shopRoute: (context) => ShopScreen(profile: appData.profile),
        if (appData != null)
          _leaderboardRoute: (context) =>
              LeaderboardScreen(profile: appData.profile),
        if (appData != null)
          _playRoute: (context) => RunScreen(
            createGame: () => widget.createGame(appData.configuration),
            audio: _audio,
            profile: appData.profile,
          ),
      },
    );
  }
}
