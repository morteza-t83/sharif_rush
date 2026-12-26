import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/app/app.dart';
import 'package:sharif_rush/models/run_state.dart';

import 'package:sharif_rush/services/configuration_loader.dart';
import 'package:sharif_rush/state/profile_state.dart';

import 'support/recording_audio.dart';
import 'support/test_profile_store.dart';

void main() {
  testWidgets(
    'the Persian shop shows the catalog and purchases and selects a runner',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      late TestProfileStore store;
      final data = (await tester.runAsync(() async {
        final configuration = await loadConfiguration(rootBundle);
        store = TestProfileStore(await SharedPreferences.getInstance());
        final profile = await ProfileState.open(store, configuration);
        await profile.settleRun(
          RunResult(score: 0, distance: 0, collectedCoins: 500),
        );
        return (configuration: configuration, profile: profile);
      }))!;
      addTearDown(data.profile.dispose);
      await tester.pumpWidget(
        SharifRushApp(data: data, createAudio: RecordingAudio.new),
      );
      await tester.tap(find.text('فروشگاه'));
      await tester.pumpAndSettle();

      final title = find.text('فروشگاه شخصیت‌ها');
      expect(Directionality.of(tester.element(title)), TextDirection.rtl);
      expect(find.text('موجودی سکه: ۵۰۰'), findsOneWidget);
      for (final name in [
        'دانشجوی عادی',
        'دانشجوی فارغ‌التحصیل',
        'دانشجوی رباتیک',
        'نگهبان دانشگاه',
        'استاد دانشگاه',
      ]) {
        final character = find.text(name);
        await tester.ensureVisible(character);
        expect(character, findsOneWidget);
      }
      expect(find.textContaining('قیمت: ۵۰۰ سکه'), findsNWidgets(3));
      expect(find.textContaining('قفل‌شده'), findsNWidgets(3));
      expect(find.textContaining('انتخاب‌شده'), findsNWidgets(2));

      final purchase = find.widgetWithText(FilledButton, 'خرید').first;
      await tester.ensureVisible(purchase);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(purchase);
        await data.profile.retryPendingSettlements();
      });
      await tester.pumpAndSettle();
      expect(find.text('موجودی سکه: ۰'), findsOneWidget);
      expect(find.textContaining('بازشده'), findsOneWidget);

      late Completer<void> finishSave;
      await tester.runAsync(() async {
        final saveStarted = Completer<void>();
        finishSave = Completer<void>();
        store.beforeSave = () async {
          saveStarted.complete();
          await finishSave.future;
        };
        await tester.tap(find.text('انتخاب'));
        await saveStarted.future.timeout(const Duration(seconds: 5));
      });
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      expect(data.profile.profile.selectedRunnerId, 'runner-student');
      await tester.runAsync(() async {
        finishSave.complete();
        await data.profile.retryPendingSettlements();
      });
      await tester.pumpAndSettle();
      expect(find.textContaining('انتخاب‌شده'), findsNWidgets(2));
      expect(data.profile.profile.selectedRunnerId, 'runner-campus');
      expect(data.profile.profile.selectedChaserId, 'chaser-guard');
    },
  );
}
