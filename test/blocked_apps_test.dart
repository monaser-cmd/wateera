import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wateera/app.dart';
import 'package:wateera/core/clock.dart';
import 'package:wateera/data/blocked_apps.dart';
import 'package:wateera/data/models.dart';
import 'package:wateera/data/store.dart';
import 'package:wateera/services/prayer_engine.dart';
import 'package:wateera/services/quiet_mode.dart';
import 'package:wateera/state/app_state.dart';

class FakeQuietModeBase implements QuietModeService {
  @override
  Future<QuietModeState> status() async => const QuietModeState(QuietStatus.ready);

  @override
  Future<bool> requestAccess() async => true;

  @override
  Future<bool> start(List<String> packages) async => true;

  @override
  Future<void> stop() async {}

  @override
  void attachEndHandler(void Function() handler) {}

  @override
  Future<List<InstalledApp>> listApps() async =>
      const <InstalledApp>[InstalledApp(packageName: 'com.example.one', label: 'تطبيق تجريبي')];
}

class EmptyDeviceQuiet extends FakeQuietModeBase {
  @override
  Future<List<InstalledApp>> listApps() async => const <InstalledApp>[];
}

Future<AppState> pumpApps(WidgetTester tester, {QuietModeService? quiet, AppSettings? settings}) async {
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
        (settings ?? const AppSettings(onboardingDone: true, cityId: 'alexandria')).toJson()),
  });
  final AppState app = AppState(
    store: store,
    clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
    quietMode: quiet ?? FakeQuietModeBase(),
    autoTick: false,
  );
  await app.init();
  await tester.pumpWidget(WateeraApp(store: store, appState: app));
  await tester.pumpAndSettle();
  return app;
}

void main() {
  test('قبل ما المستخدم يختار، مفيش تطبيقات ممنوعة متخيّلة', () async {
    PrayerEngine.ensureTimezones();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{}),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
      quietMode: FakeQuietModeBase(),
      autoTick: false,
    );
    await app.init();

    expect(app.blockedPackages, isEmpty);
    expect(app.settings.blockedPackagesChosen, isFalse);
  });

  test('لو المستخدم شال كل التطبيقات، الاختيار بيفضل فاضي ومش بيرجع للافتراضي', () async {
    PrayerEngine.ensureTimezones();
    final AppState app = AppState(
      store: MemoryStore(<String, String>{}),
      clock: FixedClock(DateTime.utc(2026, 12, 10, 7, 5)),
      quietMode: FakeQuietModeBase(),
      autoTick: false,
    );
    await app.init();

    await app.patchSettings((AppSettings current) =>
        current.copyWith(blockedPackages: const <String>[], blockedPackagesChosen: true));

    expect(app.blockedPackages, isEmpty);
    expect(app.settings.blockedPackagesChosen, isTrue);
  });

  testWidgets('كارت التطبيقات بيقول «اختار» قبل الاختيار مش رقم متخيّل',
      (WidgetTester tester) async {
    await pumpApps(tester);

    expect(find.text('اختار التطبيقات'), findsWidgets);
    expect(find.text('8'), findsNothing);
  });

  testWidgets('شاشة التطبيقات من غير لستة من الجهاز بتقول الحقيقة مش تطبيقات مخترعة',
      (WidgetTester tester) async {
    await pumpApps(tester, quiet: EmptyDeviceQuiet());

    await tester.tap(find.text('التطبيقات').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('مش عارفين نقرا تطبيقات الجهاز'), findsOneWidget);
    expect(find.text('إنستجرام'), findsNothing);
    expect(find.text('تيك توك'), findsNothing);
  });
}
