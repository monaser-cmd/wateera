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

Future<AppState> pumpBig(WidgetTester tester, {double scale = 2.0}) async {
  PrayerEngine.ensureTimezones();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
  testWidgets('حلقة الصلاة ليها وصف مقروء لقارئ الشاشة', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pumpBig(tester, scale: 1.0);

    expect(find.bySemanticsLabel(RegExp('الوقفة الجاية')), findsWidgets);
    handle.dispose();
  });

  testWidgets('شاشة اليوم بتكبر مع تكبير الخط من غير overflow',
      (WidgetTester tester) async {
    await pumpBig(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('شاشة الجلسة بتكبر مع تكبير الخط من غير overflow',
      (WidgetTester tester) async {
    final AppState app = await pumpBig(tester);
    app.session.start(25);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('أزرار السهم في السجل ليها tooltip', (WidgetTester tester) async {
    await pumpBig(tester, scale: 1.0);

    await tester.tap(find.text('الإحصائيات').last);
    await tester.pumpAndSettle();

    expect(find.byTooltip('الشهر اللي فات'), findsOneWidget);
    expect(find.byTooltip('الشهر اللي جاي'), findsOneWidget);
  });
}
