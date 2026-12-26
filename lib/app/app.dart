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

class SharifRushApp extends StatelessWidget {
  const SharifRushApp({
    super.key,
    this.data,
    this.createGame = SharifRushGame.new,
    this.createAudio = FlameRunAudio.new,
  });

  static const _shopRoute = '/shop';
  static const _playRoute = '/play';
  static const _leaderboardRoute = '/leaderboard';
  final AppData? data;
  final RunAudio Function() createAudio;
  final SharifRushGame Function(GameConfiguration) createGame;

  @override
  Widget build(BuildContext context) {
    final appData = data;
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
            createGame: () => createGame(appData.configuration),
            createAudio: createAudio,
            profile: appData.profile,
          ),
      },
    );
  }
}
