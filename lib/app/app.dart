import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../features/menu/main_menu.dart';
import 'bootstrap.dart';

class SharifRushApp extends StatelessWidget {
  const SharifRushApp({super.key, this.data});

  static const _playRoute = '/play';
  final AppData? data;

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
              onStart: (context) => Navigator.pushNamed(context, _playRoute),
            ),
      routes: {
        _playRoute: (context) => Scaffold(
          appBar: AppBar(title: const Text('شروع')),
          body: const SafeArea(
            child: Center(child: Text('مسیر مسابقه در حال آماده‌سازی است.')),
          ),
        ),
      },
    );
  }
}
