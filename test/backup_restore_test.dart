import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

const String kBackup = '{"settings":{"onboardingDone":true,"cityId":"cairo"},'
    '"sessions":[],"tasks":[],"prayers":[]}';

Future<AppState> pumpBackup(WidgetTester tester) async {
  PrayerEngine.ensureTimezones();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(1170, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final MemoryStore store = MemoryStore(<String, String>{
    'wateera.settings.v1': jsonEncode(
        const AppSettings(onboardingDone: true, cityId: 'alexandria').toJson()),
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: FakeQuietMode(),
    autoTick: false,
  );
  await app.init();
  await tester.pumpWidget(WateeraApp(store: store, appState: app));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('الاسترجاع بيطلب تأكيد قبل ما يلمس الإعدادات',
      (WidgetTester tester) async {
    final AppState app = await pumpBackup(tester);

    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('نسخة احتياطية'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسخة احتياطية'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, kBackup);
    await tester.pumpAndSettle();
    await tester.tap(find.text('استرجاع').last);
    await tester.pumpAndSettle();

    // لسه ما اتنفذش: في سؤال الأول.
    expect(app.settings.cityId, 'alexandria');
    expect(find.textContaining('هيستبدل'), findsOneWidget);

    await tester.tap(find.textContaining('أيوه'));
    await tester.pumpAndSettle();

    expect(app.settings.cityId, 'cairo');
  });

  testWidgets('لو المستخدم قال لأ، مفيش حاجة بتتغيّر', (WidgetTester tester) async {
    final AppState app = await pumpBackup(tester);

    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('نسخة احتياطية'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسخة احتياطية'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, kBackup);
    await tester.pumpAndSettle();
    await tester.tap(find.text('استرجاع').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('لأ'));
    await tester.pumpAndSettle();

    expect(app.settings.cityId, 'alexandria');
  });
}
