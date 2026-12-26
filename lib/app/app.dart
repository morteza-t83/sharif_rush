import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/leaderboard/leaderboard_screen.dart';
import '../features/menu/main_menu.dart';
import '../features/shop/shop_screen.dart';
import '../game/sharif_rush_game.dart';
import '../models/game_configuration.dart';
import '../services/profile_store.dart';
import '../services/run_audio.dart';
import 'bootstrap.dart';
import 'run_screen.dart';
import 'startup_screen.dart';

class SharifRushApp extends StatefulWidget {
  const SharifRushApp({
    super.key,
    this.data,
    this.createGame = SharifRushGame.new,
    this.createAudio = FlameRunAudio.new,
    this.loadData = loadAppData,
  });

  final AppData? data;
  final RunAudio Function() createAudio;
  final SharifRushGame Function(GameConfiguration) createGame;
  final Future<AppData> Function({bool recoverProfile}) loadData;

  @override
  State<SharifRushApp> createState() => _SharifRushAppState();
}

class _SharifRushAppState extends State<SharifRushApp>
    with WidgetsBindingObserver {
  static const _shopRoute = '/shop';
  static const _playRoute = '/play';
  static const _leaderboardRoute = '/leaderboard';

  late final RunAudio _audio;
  AppData? _loadedData;
  Object? _loadError;
  bool _isLoading = false;
  bool _musicPlaying = false;

  AppData? get _appData => widget.data ?? _loadedData;

  @override
  void initState() {
    super.initState();
    _audio = widget.createAudio();
    WidgetsBinding.instance.addObserver(this);
    _appData?.profile.addListener(_syncAudio);
    _syncAudio();
    if (_appData == null) unawaited(_load());
  }

  @override
  void didUpdateWidget(SharifRushApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldProfile = (oldWidget.data ?? _loadedData)?.profile;
    final profile = _appData?.profile;
    if (oldProfile != profile) {
      oldProfile?.removeListener(_syncAudio);
      profile?.addListener(_syncAudio);
      _syncAudio();
    }
    if (_appData == null && _loadError == null) unawaited(_load());
  }

  Future<void> _load({bool recoverProfile = false}) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final data = await widget.loadData(recoverProfile: recoverProfile);
      if (!mounted) {
        disposeAppData(data);
        return;
      }
      setState(() => _loadedData = data);
      if (widget.data == null) {
        data.profile.addListener(_syncAudio);
        _syncAudio();
      }
    } catch (error, stack) {
      if (error is! UnreadablePlayerProfile) {
        debugPrint('Game startup failed: $error\n$stack');
      }
      if (mounted) setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncAudio();

  void _syncAudio() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final foreground =
        lifecycle == null || lifecycle == AppLifecycleState.resumed;
    final profile = _appData?.profile.profile;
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
    _appData?.profile.removeListener(_syncAudio);
    WidgetsBinding.instance.removeObserver(this);
    _audio.dispose();
    if (_loadedData case final data?) disposeAppData(data);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appData = _appData;
    return MaterialApp(
      title: 'فرار از شریف',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        fontFamily: 'Vazirmatn',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B58)),
      ),
      home: appData == null
          ? StartupScreen(
              isLoading: _isLoading,
              unreadableProfile: _loadError is UnreadablePlayerProfile,
              onRetry: _load,
              onRecover: () => _load(recoverProfile: true),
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
