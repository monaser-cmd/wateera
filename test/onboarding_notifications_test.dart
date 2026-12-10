import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;
import 'notification_schedule_test.dart' show FakeNotifications;

Future<AppState> pumpOnboarding(WidgetTester tester, FakeNotifications notifications) async {
  PrayerEngine.ensureTimezones();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(1170, 6000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final MemoryStore store = MemoryStore(<String, String>{});
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: FakeQuietMode(),
    notifications: notifications,
    autoTick: false,
  );
  await app.init();
  await tester.pumpWidget(WateeraApp(store: store, appState: app));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('التهيئة بتطلب إذن الإشعارات في الآخر', (WidgetTester tester) async {
    final FakeNotifications notifications = FakeNotifications();
    final AppState app = await pumpOnboarding(tester, notifications);

    // آخر صفحة في التهيئة.
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }

    expect(find.text('إشعارات الصلاة'), findsWidgets);
    await tester.tap(find.text('فعّل الإشعارات'));
    await tester.pumpAndSettle();

    expect(find.textContaining('الإشعارات شغالة'), findsOneWidget);
    // الإذن لوحده مش كفاية: لازم إشعارات الصلاة تبقى مفعّلة، وإلا المستخدم
    // بيدّي إذن وبيستنى إشعار مش جاي.
    expect(app.settings.prayerNotifications, isTrue);
    expect(app.settings.onboardingDone, isFalse);

    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(app.settings.onboardingDone, isTrue);
  });

  testWidgets('لو المستخدم رفض، التهيئة بتكمّل عادي', (WidgetTester tester) async {
    final FakeNotifications notifications = FakeNotifications()..grant = false;
    final AppState app = await pumpOnboarding(tester, notifications);

    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('التالي'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('فعّل الإشعارات'));
    await tester.pumpAndSettle();

    expect(find.textContaining('من غير إشعارات'), findsOneWidget);
    expect(app.settings.onboardingDone, isFalse);
  });
}
