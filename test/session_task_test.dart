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

Future<AppState> pumpWithTask(WidgetTester tester) async {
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
  // شاشة اليوم بتعرض كارت الوقفة الشغالة بس، فالمهمة لازم تكون فيها.
  await app.addTask('مراجعة الفصل', app.plan.activeSegment.start);
  await tester.pumpWidget(WateeraApp(store: store, appState: app));
  await tester.pumpAndSettle();
  return app;
}

String activeTaskId(AppState app) =>
    app.tasksForSegment(app.plan.activeSegment.start).single.id;

void main() {
  test('الجلسة بتسجّل المهمة اللي اشتغلت عليها', () async {
    PrayerEngine.ensureTimezones();
    final FixedClock clock = FixedClock(DateTime.utc(2026, 12, 10, 7, 5));
    final AppState app = AppState(
      store: MemoryStore(<String, String>{}),
      clock: clock,
      quietMode: FakeQuietMode(),
      autoTick: false,
    );
    await app.init();

    app.session.start(25, taskId: 't1');
    expect(app.session.taskId, 't1');
    clock.value = clock.now().add(const Duration(minutes: 10));
    app.session.tick();
    app.session.end();

    expect(app.sessions.single.taskId, 't1');
  });

  testWidgets('زر التركيز على المهمة بيبدأ جلسة مربوطة بيها',
      (WidgetTester tester) async {
    final AppState app = await pumpWithTask(tester);
    final String id = activeTaskId(app);

    await tester.tap(find.byKey(Key('task-focus-$id')));
    await tester.pumpAndSettle();
    // شيت المدة بيظهر زي أي جلسة، وبعد اختيار المدة بتبدأ الجلسة مربوطة بالمهمة.
    await tester.tap(find.text('25').first);
    await tester.pumpAndSettle();

    expect(app.session.taskId, id);
    expect(app.session.isActive, isTrue);
  });

  testWidgets('شاشة الجلسة بتقول على أي مهمة بتشتغل', (WidgetTester tester) async {
    final AppState app = await pumpWithTask(tester);
    final String id = activeTaskId(app);

    await tester.tap(find.byKey(Key('task-focus-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('مراجعة الفصل'), findsWidgets);
    expect(find.textContaining('بتشتغل على'), findsWidgets);
    expect(app.session.taskId, id);
  });
}
