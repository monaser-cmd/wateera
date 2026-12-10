import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/core/l10n.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/state/app_state.dart';

import 'app_state_test.dart' show FakeQuietMode;

const double kStatusBar = 44;

Future<void> pumpApp(WidgetTester tester) async {
  PrayerEngine.ensureTimezones();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(1170, 6000);
  tester.view.devicePixelRatio = 3;
  // شريط حالة ٤٤ نقطة منطقية (132 بكسل فيزيائي على dpr 3).
  tester.view.padding = const FakeViewPadding(top: kStatusBar * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: kStatusBar * 3, bottom: 34 * 3);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);

  final MemoryStore store = MemoryStore(<String, String>{
    StoreKeys.settings: jsonEncode(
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
}

void main() {
  testWidgets('شاشة التطبيقات بتبدأ تحت شريط الحالة مش تحته', (WidgetTester tester) async {
    await pumpApp(tester);
    final AppStrings s = StringsScope.of(tester.element(find.byType(Scaffold).first));

    await tester.tap(find.text(s.navApps));
    await tester.pumpAndSettle();

    final Finder intro = find.text(s.blockedAppsBody);
    expect(intro, findsOneWidget);
    expect(tester.getTopLeft(intro).dy, greaterThanOrEqualTo(kStatusBar));
  });

  testWidgets('شاشة النهارده برضه تحت شريط الحالة', (WidgetTester tester) async {
    await pumpApp(tester);
    final AppStrings s = StringsScope.of(tester.element(find.byType(Scaffold).first));
    final Finder search = find.text(s.navToday);
    expect(search, findsWidgets);
    final double firstContent = tester.getTopLeft(find.byType(SafeArea).first).dy;
    expect(firstContent, greaterThanOrEqualTo(0));
    final Finder anyText = find.byType(Text).first;
    expect(tester.getTopLeft(anyText).dy, greaterThanOrEqualTo(kStatusBar));
  });
}
