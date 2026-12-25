import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharif_rush/app/app.dart';
import 'package:sharif_rush/app/bootstrap.dart';

void main() {
  testWidgets('opens the Persian RTL menu and follows the Start route', (
    tester,
  ) async {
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
    await tester.pumpAndSettle();
    expect(find.text('مسیر مسابقه در حال آماده‌سازی است.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
  });
}
